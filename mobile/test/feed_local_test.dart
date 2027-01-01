import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/data/photos.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';

import 'local_supabase.dart';

/// Two neighbours on the real database, see local_supabase.dart.
void main() {
  test('profile, posts, comments, likes and blocks', () async {
    HttpOverrides.global = null; // flutter_test blocks the network
    final aminaDb = await join('Amina');
    final bilalDb = await join('Bilal');
    final aminaProfile = ProfileRepository(aminaDb);
    final amina = FeedRepository(aminaDb);
    final aminaPhotos = PhotoRepository(aminaDb);
    final bilalProfile = ProfileRepository(bilalDb);
    final bilal = FeedRepository(bilalDb);
    final bilalPhotos = PhotoRepository(bilalDb);
    // Somewhere in the Pacific, away from the posts of earlier runs.
    final lat = -20 - Random().nextInt(20000) / 1000;
    final lng = -130 + Random().nextInt(20000) / 1000;

    // A new account has a name and no area, and cannot post.
    var p = await aminaProfile.load();
    expect((p.name, p.bio, p.hasArea, p.radiusKm), ('Amina', '', false, 5));
    expect(await amina.page(), isEmpty);
    await expectLater(amina.publish('Amina', 'Hi'), throwsA(Failure.other));

    await aminaProfile.save(
      name: 'Amina Khan',
      bio: 'Gardener',
      city: 'Lahore',
      hood: 'Maple Park',
    );
    await aminaProfile.saveArea((lat: lat, lng: lng));
    await aminaProfile.saveRadius(2);
    p = await aminaProfile.load();
    expect(
      (p.name, p.bio, p.city, p.hood, p.hasArea, p.radiusKm),
      ('Amina Khan', 'Gardener', 'Lahore', 'Maple Park', true, 2),
    );

    // About 3.3 km north, shown as 4: outside 2 km, inside 5 km.
    await bilalProfile.saveArea((lat: lat + .03, lng: lng));
    final post = await amina.publish('Amina Khan', 'Drill to lend **today**');
    await bilal.publish('Bilal', 'Hello from the north');
    expect((await amina.page()).map((x) => x.who), ['Amina K.']);
    await aminaProfile.saveRadius(5);
    expect((await amina.page()).map((x) => x.who), ['Bilal', 'Amina K.']);

    var seen = (await bilal.page()).last;
    expect(
      (seen.id, seen.who, seen.text, seen.mine, seen.liked, seen.edited),
      (post.id, 'Amina K.', 'Drill to lend **today**', false, false, false),
    );
    expect(seen.km, 4);

    // Repeating a like or an unlike changes nothing.
    await bilal.setLike(post.id, on: true);
    await bilal.setLike(post.id, on: true);
    seen = (await bilal.page()).last;
    expect((seen.likes, seen.liked), (1, true));
    await bilal.setLike(post.id, on: false);
    await bilal.setLike(post.id, on: false);
    seen = (await bilal.page()).last;
    expect((seen.likes, seen.liked), (0, false));

    final comment = await bilal.addComment(post.id, 'Bilal', 'Me please');
    final read = (await amina.comments(post.id)).single;
    expect((read.who, read.text, read.mine), ('Bilal', 'Me please', false));
    // Someone else's comment or post stays as it is.
    await amina.deleteComment(comment.id);
    await bilal.edit(post.id, 'Hacked');
    await bilal.delete(post.id);
    seen = (await bilal.page()).last;
    expect((seen.text, seen.comments), ('Drill to lend **today**', 1));
    await bilal.deleteComment(comment.id);
    expect(await amina.comments(post.id), isEmpty);

    await amina.edit(post.id, 'Drill to lend');
    seen = (await bilal.page()).last;
    expect((seen.text, seen.edited, seen.comments), ('Drill to lend', true, 0));

    // 25 more posts come in two pages without gaps or repeats.
    await Future.wait([
      for (var i = 0; i < 25; i++) amina.publish('Amina Khan', 'Post $i'),
    ]);
    final first = await bilal.page();
    expect(first, hasLength(FeedRepository.pageSize));
    final second = await bilal.page(after: first.last);
    expect({...first, ...second}.map((x) => x.id).toSet(), hasLength(27));
    expect(second, hasLength(7));

    await amina.delete(post.id);
    expect(
      (await bilal.page(after: first.last)).map((x) => x.id),
      isNot(contains(post.id)),
    );

    // Saved and muted.
    final other = (await bilal.page()).last;
    await bilal.setSaved(other.id, on: true);
    await bilal.setSaved(other.id, on: true); // twice is fine
    expect((await bilal.saved()).single.id, other.id);
    expect((await bilal.one(other.id))!.saved, isTrue);
    await bilal.setSaved(other.id, on: false);
    expect(await bilal.saved(), isEmpty);
    await bilalProfile.mute(other.authorId, hours: 8);
    await bilalProfile.mute(other.authorId);
    expect(await bilalProfile.muted(), {other.authorId: other.who});
    await bilalProfile.unmute(other.authorId);
    expect(await bilalProfile.muted(), isEmpty);
    await aminaPhotos.removeUnused(); // nothing yet: a day must pass

    // Photos: a neighbour opens what is posted and nothing else.
    final jpeg = img.encodeJpg(img.Image(width: 8, height: 8));
    final posted = await aminaPhotos.upload(jpeg);
    final face = await aminaPhotos.upload(jpeg);
    final draft = await aminaPhotos.upload(jpeg);
    await amina.publish('Amina Khan', 'With photo', [posted]);
    await aminaProfile.saveAvatar(face);
    expect((await aminaProfile.load()).avatar, face);
    final shown = (await bilal.page()).first;
    expect((shown.media.single, shown.avatar), (posted, face));
    expect(await bilalPhotos.download(posted), jpeg);
    expect(await bilalPhotos.download(face), jpeg);
    await expectLater(bilalPhotos.download(draft), throwsA(Failure.other));
    await expectLater(
      bilal.publish('Bilal', 'Stolen', [draft]),
      throwsA(Failure.other),
    );
    await bilalPhotos.remove(posted); // not theirs: nothing happens
    expect(await bilalPhotos.download(posted), jpeg);
    await aminaPhotos.remove(draft);
    await expectLater(aminaPhotos.download(draft), throwsA(Failure.other));
    // Only JPEG, up to 3 MB.
    await expectLater(
      aminaPhotos.upload(Uint8List(3 * 1024 * 1024 + 1)),
      throwsA(Failure.other),
    );

    await bilal.report('post', first.first.id, 'spam');
    final aminaId = first.first.authorId;
    await bilalProfile.block(aminaId);
    await bilalProfile.block(aminaId);
    expect(await bilalProfile.blocked(), {aminaId: 'Amina K.'});
    expect((await bilal.page()).map((x) => x.who), ['Bilal']);
    await expectLater(bilalPhotos.download(posted), throwsA(Failure.other));
    await expectLater(bilalPhotos.download(face), throwsA(Failure.other));
    expect((await amina.page()).map((x) => x.who).toSet(), {'Amina K.'});
    await bilalProfile.unblock(aminaId);
    expect(await bilalProfile.blocked(), isEmpty);
    expect(await bilal.page(), hasLength(20));
  }, skip: skipUnlessLocal);

  test('an unreachable server reads as offline', () async {
    HttpOverrides.global = null;
    final db = testClient('http://127.0.0.1:1');
    await expectLater(
      FeedRepository(db).report('post', 'x', 'spam'),
      throwsA(Failure.offline),
    );
    await expectLater(
      PhotoRepository(db).download('x/y.jpg'),
      throwsA(Failure.offline),
    );
    // Signed out in the middle of something: an ordinary failure, not a crash.
    await expectLater(FeedRepository(db).page(), throwsA(Failure.other));
  });
}

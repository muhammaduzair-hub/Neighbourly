import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/features/events/data/event_repository.dart';
import 'package:neighbourly/features/explore/data/help_repository.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/messages/data/activity_repository.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';

import 'local_supabase.dart';

/// Three neighbours on the real database, see local_supabase.dart.
void main() {
  test('things that happen arrive live and can be read', () async {
    HttpOverrides.global = null; // flutter_test blocks the network
    final [a, b, c] = await Future.wait([
      for (final name in ['Amina Khan', 'Bilal', 'Carla']) join(name),
    ]);
    // Somewhere in the Pacific, away from earlier runs.
    final lat = -20 - Random().nextInt(20000) / 1000;
    final lng = -110 + Random().nextInt(20000) / 1000;
    for (final db in [a, b, c]) {
      await ProfileRepository(db).saveArea((lat: lat, lng: lng));
    }
    final (amina, bilal, carla) = (
      ActivityRepository(a),
      ActivityRepository(b),
      ActivityRepository(c),
    );
    Future<List<String>> list(ActivityRepository of) async => [
      for (final x in await of.list())
        '${x.who} ${x.kind} ${x.title}${x.read ? '' : '*'}',
    ];
    Future<void> next(Stream<void> changes) =>
        changes.first.timeout(const Duration(seconds: 10));
    final forAmina = amina.changes().asBroadcastStream();
    final forCarla = carla.changes().asBroadcastStream();
    await Future.wait([next(forAmina), next(forCarla)]);
    // Two of these can come while the connection gets ready.
    await Future<void>.delayed(const Duration(seconds: 2));
    var carlaHeard = 0;
    forCarla.listen((_) => carlaHeard++);

    final post = await FeedRepository(a).publish('Amina', 'Drill to lend');
    var heard = next(forAmina);
    await FeedRepository(b).addComment(post.id, 'Bilal', 'Is it free?');
    await heard;
    expect(await list(amina), ['Bilal comment Drill to lend*']);
    final first = (await amina.list()).single;
    expect((first.type, first.itemId, first.mine), ('post', post.id, true));
    expect((await FeedRepository(a).one(post.id))!.comments, 1);

    // The same thing again makes it unread again.
    await amina.markRead(first.at, id: first.id);
    expect(await list(amina), ['Bilal comment Drill to lend']);
    heard = next(forAmina);
    await FeedRepository(b).addComment(post.id, 'Bilal', 'Tonight?');
    await heard;
    await amina.markRead(first.at); // what was on screen is older
    expect(await list(amina), ['Bilal comment Drill to lend*']);

    final help = await HelpRepository(a)
        .ask(title: 'Ladder', category: 'Tools & DIY', text: 'For an hour');
    await HelpRepository(b).offer(help, 'I have one');
    final helper = (await HelpRepository(a).offers(help)).single.helperId;
    await HelpRepository(a).choose(help, helper, 'River Rd 5');
    expect(await list(bilal), ['Amina K. chosen Ladder*']);
    expect(carlaHeard, 0);

    // Bilal takes the last place, Carla waits and moves up.
    final event = await EventRepository(a).create(
      title: 'Dinner',
      text: 'Bring something',
      area: 'Hall',
      address: '',
      at: DateTime.now().add(const Duration(days: 2)),
      limit: 2,
    );
    await EventRepository(b).join(event);
    await EventRepository(c).join(event);
    expect(await list(carla), isEmpty);
    heard = next(forCarla);
    await EventRepository(b).leave(event);
    await heard;
    expect(await list(carla), ['null place Dinner*']);
    await EventRepository(a).cancel(event);
    expect((await list(carla)).first, 'null cancelled Dinner*');
    expect((await list(amina)).first, 'Carla joined Dinner*');

    final last = (await amina.list()).first;
    await amina.markRead(last.at);
    expect((await amina.list()).where((x) => !x.read), isEmpty);
    expect((await list(carla)).first, 'null cancelled Dinner*');
    for (final db in [a, b, c]) {
      await db.dispose();
    }
  }, skip: skipUnlessLocal);
}

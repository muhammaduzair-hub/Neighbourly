import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/data/photos.dart';
import 'package:neighbourly/features/events/data/event_repository.dart';
import 'package:neighbourly/features/explore/data/help_repository.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';

import 'local_supabase.dart';

/// Three neighbours on the real database, see local_supabase.dart.
void main() {
  test(
    'help from asking to thanks, events from planning to cancelling',
    () async {
      HttpOverrides.global = null; // flutter_test blocks the network
      final [a, b, c] = [
        for (final name in ['Amina Khan', 'Bilal', 'Carla']) await join(name),
      ];
      final (amina, bilal, carla) = (
        HelpRepository(a),
        HelpRepository(b),
        HelpRepository(c),
      );

      // Without an area nothing can be asked.
      Future<String> ask([List<String> media = const []]) => amina.ask(
        title: 'Ladder',
        category: 'Tools & DIY',
        text: 'For an hour',
        preferred: DateTime(2027, 1, 2, 9),
        media: media,
      );
      await expectLater(ask(), throwsA(Failure.other));

      // Somewhere in the Pacific, away from earlier runs.
      final lat = -20 - Random().nextInt(20000) / 1000;
      final lng = -130 + Random().nextInt(20000) / 1000;
      for (final db in [a, b, c]) {
        await ProfileRepository(db).saveArea((lat: lat, lng: lng));
      }

      final jpeg = img.encodeJpg(img.Image(width: 8, height: 8));
      final photo = await PhotoRepository(a).upload(jpeg);
      final id = await ask([photo]);
      var seen = (await bilal.nearby()).single;
      expect(
        (seen.id, seen.who, seen.title, seen.category, seen.text, seen.km),
        (id, 'Amina K.', 'Ladder', 'Tools & DIY', 'For an hour', 1.0),
      );
      expect(seen.preferred, DateTime(2027, 1, 2, 9));
      expect((seen.mine, seen.offered, seen.responses), (false, false, 0));
      expect(await PhotoRepository(b).download(seen.media.single), jpeg);

      // Sending twice is one offer.
      await bilal.offer(id, 'I have one');
      await bilal.offer(id, 'I have one');
      await carla.offer(id, 'Me too');
      final offers = await amina.offers(id);
      expect(offers.map((o) => '${o.who}: ${o.text}'), [
        'Bilal: I have one',
        'Carla: Me too',
      ]);
      await amina.choose(id, offers.first.helperId, 'Elm Rd 5');
      seen = (await bilal.one(id))!;
      expect(
        (seen.chosenMe, seen.offered, seen.address),
        (true, true, 'Elm Rd 5'),
      );
      seen = (await carla.one(id))!;
      expect((seen.chosenMe, seen.offered, seen.address), (false, true, null));

      await bilal.withdraw(id);
      seen = (await amina.one(id))!;
      expect((seen.helperId, seen.address, seen.responses), (null, null, 1));
      await amina.choose(id, offers.last.helperId, null);
      await amina.resolve(id);
      await amina.thank(id);
      seen = (await carla.nearby()).single;
      expect((seen.resolved, seen.thanked, seen.chosenMe), (true, true, true));
      expect(await bilal.nearby(), isEmpty); // done, and not his
      await amina.delete(id);
      expect(await carla.one(id), isNull);

      // Events: two places, the host has one of them.
      final (host, guest, late) = (
        EventRepository(a),
        EventRepository(b),
        EventRepository(c),
      );
      final at = DateTime.now().add(const Duration(days: 2));
      final start = DateTime(at.year, at.month, at.day, 19);
      final dinner = await host.create(
        title: 'Dinner',
        text: 'Bring a dish',
        area: 'Park hall',
        address: 'Park Rd 1',
        at: start,
        limit: 2,
      );
      var e = (await guest.nearby()).single;
      expect(
        (e.id, e.host, e.title, e.area, e.address, e.at, e.limit, e.going),
        (dinner, 'Amina K.', 'Dinner', 'Park hall', null, start, 2, 1),
      );
      // Both want the last place at the same moment.
      await Future.wait([guest.join(dinner), late.join(dinner)]);
      final both = [(await guest.one(dinner))!, (await late.one(dinner))!];
      expect(
        both.where((x) => x.joined && x.address == 'Park Rd 1'),
        hasLength(1),
      );
      expect(both.where((x) => x.waiting && x.address == null), hasLength(1));
      expect(both.map((x) => x.going), [2, 2]);

      final (inside, waiting) = both.first.joined
          ? (guest, late)
          : (late, guest);
      await inside.leave(dinner);
      e = (await waiting.one(dinner))!;
      expect((e.joined, e.address), (true, 'Park Rd 1'));
      expect(await host.people(dinner), hasLength(2));
      await ProfileRepository(waiting == guest ? b : c)
          .saveSettings({for (final f in AppStore.savedFlags) f: false});
      expect(
        (await ProfileRepository(
          waiting == guest ? b : c,
        ).load()).settings.values,
        everyElement(isFalse),
      );
      expect((await inside.people(dinner)).map((p) => p.name), ['Amina K.']);

      final question = await inside.addComment(dinner, 'x', 'Vegetarian?');
      expect((await host.comments(dinner)).single.text, 'Vegetarian?');
      await host.deleteComment(question.id); // not theirs: nothing happens
      expect(await host.comments(dinner), hasLength(1));
      await inside.deleteComment(question.id);
      expect(await host.comments(dinner), isEmpty);

      Future<void> edit(EventRepository who, int limit) => who.edit(
        dinner,
        title: 'Late dinner',
        area: 'Park hall',
        address: '',
        at: start.add(const Duration(hours: 1)),
        limit: limit,
      );
      await edit(guest, 9); // not theirs: nothing happens
      expect((await guest.one(dinner))!.title, 'Dinner');
      await edit(host, 9);
      e = (await host.one(dinner))!;
      expect((e.title, e.limit, e.address), ('Late dinner', 9, null));
      await inside.join(dinner);
      await expectLater(edit(host, 2), throwsA(Failure.other));

      await FeedRepository(b).report('event', dinner, 'spam');
      await FeedRepository(b).report('help', id, 'spam');
      await host.cancel(dinner);
      expect((await guest.nearby()).single.cancelled, isTrue);
      await inside.leave(dinner);
      await expectLater(inside.join(dinner), throwsA(Failure.other));
    },
    skip: skipUnlessLocal,
  );
}

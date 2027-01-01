import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/data/once.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/features/explore/data/service_repository.dart';
import 'package:neighbourly/features/messages/data/activity_repository.dart';
import 'package:neighbourly/features/messages/data/chat_repository.dart';
import 'package:neighbourly/features/orders/data/order_repository.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';

import 'local_supabase.dart';

/// An order from request to review on the real database, see
/// local_supabase.dart.
void main() {
  // Somewhere in the Pacific, away from earlier runs.
  final area = (
    lat: -20 - Random().nextInt(20000) / 1000,
    lng: -130 + Random().nextInt(20000) / 1000,
  );

  test('from service to review', () async {
    HttpOverrides.global = null; // flutter_test blocks the network
    final [a, b] = await Future.wait([join('Amina Khan'), join('Bilal Shah')]);
    final offers = ServiceRepository(a), sees = ServiceRepository(b);
    Future<void> offer() => offers.save(
      title: 'Fuse boards',
      category: 'Electrician',
      text: 'Checks',
      price: null,
      radiusKm: 5,
    );
    await expectLater(offer(), throwsA(Failure.other)); // no area yet
    for (final db in [a, b]) {
      await ProfileRepository(db).saveArea(area);
    }
    await offer();
    final day = DateTime.now().add(const Duration(days: 3));
    await ProfileRepository(a).saveWorkDays({day.weekday});
    var s = (await sees.nearby()).single;
    expect((s.who, s.mine, s.rating), ('Amina K.', false, null));
    expect(s.workDays, {day.weekday});

    final buys = OrderRepository(b), sells = OrderRepository(a);
    final told = sells.changes().take(2).toList(); // connected, then an order
    final id = newId();
    await Future<void>.delayed(const Duration(seconds: 2));
    Future<void> request(DateTime day, {int? price}) => buys.request(
      id,
      s.id,
      day: day,
      part: 'morning',
      price: price,
      note: 'It trips',
    );
    await expectLater(
      request(day.add(const Duration(days: 1))),
      throwsA(Failure.other),
    );
    await expectLater(request(day, price: 500), throwsA(Failure.changed));
    await request(day); // a quote, as on screen
    await request(day); // twice is fine
    await told.timeout(const Duration(seconds: 10));

    var o = (await sells.mine()).single;
    expect(
      (o.id, o.selling, o.other, o.note),
      (id, true, 'Bilal S.', 'It trips'),
    );
    expect((o.day.day, o.part), (day.day, 'morning'));
    await sells.act(id, OrderAction.quote, amount: 4500, text: 'Parts');
    await expectLater(
      buys.act(id, OrderAction.accept, amount: 1),
      throwsA(Failure.changed),
    );
    await buys.act(id, OrderAction.accept, amount: 4500);
    await expectLater(
      ProfileRepository(a).deleteAccount(),
      throwsA(Failure.openOrders),
    );
    final at = DateTime.now().add(const Duration(hours: 11));
    o = (await buys.mine()).single;
    expect(o.workDays, {day.weekday});
    await expectLater(
      buys.act(id, OrderAction.schedule, at: at), // a closed day
      throwsA(Failure.changed),
    );
    await ProfileRepository(a).saveWorkDays({1, 2, 3, 4, 5, 6, 7});
    await buys.act(id, OrderAction.schedule, at: at);
    o = (await buys.mine()).single;
    expect(o.canStart, isTrue);
    expect(
      (o.status, o.amount, o.included),
      (OrderStatus.scheduled, 4500, 'Parts'),
    );
    expect(o.scheduledAt!.difference(at).inSeconds, 0);
    await sells.act(id, OrderAction.start);
    await sells.act(id, OrderAction.complete);
    await buys.review(id, 4, 'Quick, tidy and friendly work.', again: true);
    await sells.reply(id, 'Thank you!');
    o = (await buys.mine()).single;
    expect(
      (o.status, o.stars, o.reply),
      (OrderStatus.reviewed, 4, 'Thank you!'),
    );
    expect(o.steps.map((x) => (x.status, x.mine)), [
      (OrderStatus.requested, true),
      (OrderStatus.quoted, false),
      (OrderStatus.accepted, true),
      (OrderStatus.scheduled, true),
      (OrderStatus.inProgress, false),
      (OrderStatus.completed, false),
      (OrderStatus.reviewed, true),
    ]);
    s = (await sees.nearby()).single;
    expect((s.rating, s.reviews), (4, 1));
    expect((await sees.reviews(s.providerId)).single.who, 'Bilal S.');

    // Told about every step, and able to talk about it.
    expect((await ActivityRepository(b).list()).map((x) => x.kind), [
      'replied',
      'completed',
      'in_progress',
      'quoted',
    ]);
    await ChatRepository(a).send(
      newId(),
      o.selling ? '' : (await sells.mine()).single.otherId,
      'Hello',
      about: ChatAbout('order', id, o.title),
    );
    expect((await ChatRepository(b).chats()).single.about, 'Fuse boards');

    final mine = (await offers.nearby()).single;
    expect((mine.mine, mine.requests), (true, 1));
    await offers.save(
      id: mine.id,
      title: 'Wiring',
      category: 'Electrician',
      text: 'Checks',
      price: 900,
      radiusKm: 7,
    );
    s = (await sees.nearby()).single;
    expect((s.title, s.price, s.radiusKm), ('Wiring', 900, 7));
    await offers.setActive(mine.id, on: false);
    expect(await sees.nearby(), isEmpty);
    expect((await offers.nearby()).single.active, isFalse);
    await offers.delete(mine.id);
    expect(await offers.nearby(), isEmpty);
    expect((await buys.mine()).single.title, 'Fuse boards');
  }, skip: skipUnlessLocal);
}

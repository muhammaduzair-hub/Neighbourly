import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:neighbourly/core/data/area.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/data/once.dart';
import 'package:neighbourly/core/data/photos.dart';
import 'package:neighbourly/features/auth/data/auth_repository.dart';
import 'package:neighbourly/features/events/data/event_repository.dart';
import 'package:neighbourly/features/explore/data/help_repository.dart';
import 'package:neighbourly/features/explore/data/service_repository.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/orders/data/order_repository.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'local_supabase.dart';

/// What negative testing found, on the real server. See local_supabase.dart.
void main() {
  setUp(() => HttpOverrides.global = null); // flutter_test blocks the network

  Area ocean() => (
    lat: -20 - Random().nextInt(20000) / 1000,
    lng: -130 + Random().nextInt(20000) / 1000,
  );

  test(
    'whoever confirms the email owns the account',
    () async {
      final email = newEmail();
      final mallory = testAuth(), vera = testAuth();
      await mallory.signUp('Mallory Evil', email, 'Evil2026xyz');
      final old = await codeFor(email);
      await Future<void>.delayed(
        const Duration(seconds: 31),
      ); // the resend limit
      await vera.signUp('Vera Victim', email, 'Maple2026x');
      final code = await codeFor(email, after: old);
      await vera.verifyCode(
        email,
        code,
        name: 'Vera Victim',
        password: 'Maple2026x',
      );
      expect(vera.signedIn, isTrue);

      await expectLater(
        mallory.signIn(email, 'Evil2026xyz'),
        throwsA(AuthFailure.wrongCredentials),
      );
      final db = testClient(localUrl);
      await db.auth.signInWithPassword(email: email, password: 'Maple2026x');
      expect((await ProfileRepository(db).load()).name, 'Vera Victim');
      await ProfileRepository(db).deleteAccount();
    },
    skip: skipUnlessLocal,
    timeout: const Timeout(Duration(seconds: 60)),
  );

  test('sent twice, there once; no list of photos; few moves', () async {
    final aDb = await join('Amina'), bDb = await join('Bilal');
    final area = ocean();
    for (final db in [aDb, bDb]) {
      await ProfileRepository(db).saveArea(area);
    }
    final amina = FeedRepository(aDb);

    final key = newId();
    final first = await amina.publish('Amina', 'Once', const [], key);
    final again = await amina.publish('Amina', 'Once', const [], key);
    expect((again.id, again.cursor), (first.id, first.cursor));
    final c = newId();
    await amina.addComment(key, 'Amina', 'Hi', c);
    await amina.addComment(key, 'Amina', 'Hi', c);
    expect((await amina.comments(key)).length, 1);
    final help = HelpRepository(aDb), h = newId();
    final events = EventRepository(aDb), e = newId();
    final services = ServiceRepository(aDb), s = newId();
    for (var i = 0; i < 2; i++) {
      await help.ask(
        title: 'Ladder',
        category: 'Tools & DIY',
        text: 'x',
        key: h,
      );
      await events.create(
        title: 'Walk',
        text: 'x',
        area: 'Gate',
        address: '',
        at: DateTime.now().add(const Duration(days: 1)),
        limit: 5,
        key: e,
      );
      await services.save(
        title: 'Taps',
        category: 'Plumber',
        text: 'x',
        price: 5,
        radiusKm: 5,
        key: s,
      );
    }
    final d = newId();
    await events.addComment(e, 'Amina', 'Hi', d);
    await events.addComment(e, 'Amina', 'Hi', d);
    expect((await events.comments(e)).length, 1);
    for (final (table, owner) in [
      ('posts', 'author_id'),
      ('help_requests', 'author_id'),
      ('events', 'author_id'),
      ('service_listings', 'provider_id'),
    ]) {
      final rows = await aDb.from(table).select('id').eq(owner, aDb.me);
      expect(rows.length, 1, reason: table);
    }
    await expectLater(
      FeedRepository(bDb).publish('Bilal', 'Not mine', const [], key),
      throwsA(Failure.other),
    );

    // Bilal opens the picture of Amina, but cannot ask who has one.
    final path = await PhotoRepository(
      aDb,
    ).upload(Uint8List.fromList(img.encodeJpg(img.Image(width: 2, height: 2))));
    await ProfileRepository(aDb).saveAvatar(path);
    final bucket = bDb.storage.from('photos');
    expect(await PhotoRepository(bDb).download(path), isNotEmpty);
    expect(await bucket.list(), isEmpty);
    expect(await bucket.list(path: aDb.me), isEmpty);
    await expectLater(
      bucket.createSignedUrl(path, 60),
      throwsA(isA<StorageException>()),
    );

    // Names for the lists of hidden people, and nothing else about them.
    final bilal = ProfileRepository(bDb);
    await bilal.mute(aDb.me, hours: 8);
    expect(await bilal.muted(), {aDb.me: 'Amina'});
    await bilal.unmute(aDb.me);
    expect(await bilal.muted(), isEmpty);
    await bilal.block(aDb.me);
    expect(await bilal.blocked(), {aDb.me: 'Amina'});
    expect(
      await bDb.from('user_profiles').select('bio').eq('user_id', aDb.me),
      isEmpty,
    );

    for (var i = 1; i < 5; i++) {
      await bilal.saveArea((lat: area.lat - i, lng: area.lng));
    }
    await expectLater(
      bilal.saveArea((lat: area.lat - 9, lng: area.lng)),
      throwsA(Failure.tooManyMoves),
    );

    await PhotoRepository(aDb).removeAll();
    for (final db in [aDb, bDb]) {
      await ProfileRepository(db).deleteAccount();
    }
  }, skip: skipUnlessLocal);

  test('three at once: one order, one reply', () async {
    final aDb = await join('Amina'), bDb = await join('Bilal');
    final area = ocean();
    for (final db in [aDb, bDb]) {
      await ProfileRepository(db).saveArea(area);
    }
    await ProfileRepository(aDb).saveWorkDays({1, 2, 3, 4, 5, 6, 7});
    await ServiceRepository(aDb).save(
      title: 'Taps',
      category: 'Plumber',
      text: 'x',
      price: 5,
      radiusKm: 5,
    );
    final s = (await ServiceRepository(bDb).nearby()).single;
    final sells = OrderRepository(aDb), buys = OrderRepository(bDb);
    final id = newId();
    await Future.wait([
      for (var i = 0; i < 3; i++)
        buys.request(
          id,
          s.id,
          day: DateTime.now().add(const Duration(days: 1)),
          part: 'morning',
          price: 5,
        ),
    ]);
    expect((await buys.mine()).single.id, id);

    await sells.act(id, OrderAction.accept);
    await buys.act(
      id,
      OrderAction.schedule,
      at: DateTime.now().add(const Duration(hours: 11)),
    );
    await sells.act(id, OrderAction.start);
    await sells.act(id, OrderAction.complete);
    await buys.review(id, 4, 'Quick, tidy and friendly work.');
    final sent = await Future.wait([
      for (var i = 0; i < 3; i++)
        sells
            .reply(id, 'Reply $i')
            .then((_) => 'Reply $i')
            .catchError((_) => '', test: (e) => e == Failure.changed),
    ]);
    expect((await buys.mine()).single.reply, sent.singleWhere((r) => r != ''));
    for (final db in [aDb, bDb]) {
      await ProfileRepository(db).deleteAccount();
    }
  }, skip: skipUnlessLocal);

  test('a reported photo stays as long as its account', () async {
    final aDb = await join('Amina'), bDb = await join('Bilal');
    final area = ocean();
    for (final db in [aDb, bDb]) {
      await ProfileRepository(db).saveArea(area);
    }
    final pictures = PhotoRepository(aDb), posts = FeedRepository(aDb);
    final jpeg = Uint8List.fromList(
      img.encodeJpg(img.Image(width: 2, height: 2)),
    );
    final bad = await pictures.upload(jpeg);
    await pictures.upload(jpeg);
    final post = await posts.publish('Amina', 'Bad', [bad]);
    final bilal = FeedRepository(bDb);
    await bilal.report('post', post.id, 'spam');
    await bilal.report('post', post.id, 'other'); // thanked again, kept once
    await posts.delete(post.id);

    await pictures.remove(bad);
    expect(await pictures.download(bad), isNotEmpty);
    expect(await pictures.removeAll(), isFalse);
    final files = aDb.storage.from('photos');
    expect((await files.list(path: aDb.me)).length, 1);
    await ProfileRepository(aDb).deleteAccount();
    expect(await pictures.removeAll(), isTrue);
    expect(await files.list(path: aDb.me), isEmpty);
    await ProfileRepository(bDb).deleteAccount();
  }, skip: skipUnlessLocal);

  test('a code that is not valid any more is told apart', () async {
    final codes = testAuthClient();
    final email = newEmail();
    await testAuth().signUp('Late', email, 'Maple2026x');
    final phone = AuthRepository(testAuthClient(), codes);
    await codes.verifyOTP(
      email: email,
      token: await codeFor(email),
      type: OtpType.signup,
    );
    // Signed out everywhere, as after a password change on another phone.
    final other = testAuthClient();
    await other.signInWithPassword(email: email, password: 'Maple2026x');
    await other.signOut(scope: SignOutScope.global);
    await expectLater(
      phone.updatePassword('Maple2027x'),
      throwsA(AuthFailure.sessionOver),
    );
    await phone.forgetCode();
    await expectLater(
      phone.updatePassword('Maple2027x'),
      throwsA(AuthFailure.sessionOver),
    );
  }, skip: skipUnlessLocal);

  test('the server refuses weak passwords too', () async {
    for (final weak in ['12345678', 'abcdefgh', 'maple1']) {
      await expectLater(
        testAuth().signUp('Weak', newEmail(), weak),
        throwsA(AuthFailure.weakPassword),
        reason: weak,
      );
    }
  }, skip: skipUnlessLocal);
}

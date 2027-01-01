import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/data/once.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/data/photos.dart';
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/features/events/data/event_repository.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/messages/data/chat_repository.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';

import 'fake_data.dart' show tinyPng;
import 'local_supabase.dart';

/// Neighbours on the real database, see local_supabase.dart.
void main() {
  // Somewhere in the Pacific, away from earlier runs.
  final area = (
    lat: -20 - Random().nextInt(20000) / 1000,
    lng: -110 + Random().nextInt(20000) / 1000,
  );

  test('settings, then deleting the account with its photos', () async {
    HttpOverrides.global = null; // flutter_test blocks the network
    final [a, b] = await Future.wait([join('Amina Khan'), join('Bilal')]);
    for (final db in [a, b]) {
      await ProfileRepository(db).saveArea(area);
    }
    final amina = ProfileRepository(a);
    var p = await amina.load();
    expect((p.name, p.shownName), ('Amina Khan', 'Amina K.'));
    expect(p.settings['showEvents'], isTrue);
    final on = {for (final f in AppStore.savedFlags) f: f != 'showEvents'};
    expect(await amina.saveSettings(on), 'Amina Khan');
    p = await amina.load();
    expect(p.settings, on);

    final photos = PhotoRepository(a);
    final jpeg = cleanPhoto((tinyPng, 100));
    final path = await photos.upload(jpeg);
    await photos.upload(jpeg); // used nowhere
    await FeedRepository(a).publish('x', 'Bye', [path]);
    final post = (await FeedRepository(b).page()).single;
    expect(post.who, 'Amina Khan');
    await ChatRepository(b).send(
      newId(),
      post.authorId,
      'Hi',
      about: ChatAbout('post', post.id, post.text),
    );
    await EventRepository(a).create(
      title: 'Dinner',
      text: 'X',
      area: 'Hall',
      address: '',
      at: DateTime.now().add(const Duration(days: 2)),
      limit: 5,
    );

    final copy = await amina.export();
    expect(copy['profile']['full_name'], 'Amina Khan');
    expect(copy['posts'].single['body'], 'Bye');
    expect(copy['events'].single['title'], 'Dinner');
    expect(copy['conversations'].single['messages'].single['text'], 'Hi');
    expect(copy['photos'], hasLength(2));
    expect(await photos.download(copy['photos'].first), jpeg);

    await expectLater(amina.deleteAccount(), throwsA(Failure.other));
    await photos.removeAll();
    await amina.deleteAccount();
    expect(await FeedRepository(b).page(), isEmpty);
    expect(await EventRepository(b).nearby(), isEmpty);
    expect(await ChatRepository(b).chats(), isEmpty);
    await expectLater(PhotoRepository(b).download(path), throwsA(anything));
    await expectLater(photos.upload(jpeg), throwsA(Failure.other));
    await testAuth(a.auth).signOut();
    expect(a.auth.currentSession, isNull);
    for (final db in [a, b]) {
      await db.dispose();
    }
  }, skip: skipUnlessLocal);

  test('ten new people in a day', () async {
    HttpOverrides.global = null;
    final db = await join('Carla');
    await ProfileRepository(db).saveArea(area);
    // One after the other: the mail server and sign-up limits are shared.
    for (var i = 0; i < 11; i++) {
      final other = await join('Person $i');
      await ProfileRepository(other).saveArea(area);
      await FeedRepository(other).publish('x', 'Hello $i');
      await other.dispose();
    }
    final chats = ChatRepository(db);
    final posts = await FeedRepository(db).page();
    Future<String> write(Post p) => chats.send(
      newId(),
      p.authorId,
      'Hi',
      about: ChatAbout('post', p.id, p.text),
    );
    for (final p in posts.take(10)) {
      await write(p);
    }
    await expectLater(write(posts[10]), throwsA(Failure.tooManyChats));
    await write(posts[0]);
    expect(await chats.chats(), hasLength(10));
    await db.dispose();
  }, skip: skipUnlessLocal);
}

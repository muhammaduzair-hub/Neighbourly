import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/data/once.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/messages/data/chat_repository.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';

import 'local_supabase.dart';

/// Three neighbours on the real database, see local_supabase.dart.
void main() {
  test('write, receive live, read, page and block', () async {
    HttpOverrides.global = null; // flutter_test blocks the network
    final [a, b, c] = await Future.wait([
      for (final name in ['Amina Khan', 'Bilal', 'Carla']) join(name),
    ]);
    final (amina, bilal, carla) = (
      ChatRepository(a),
      ChatRepository(b),
      ChatRepository(c),
    );
    // Somewhere in the Pacific, away from earlier runs.
    final lat = -20 - Random().nextInt(20000) / 1000;
    final lng = -110 + Random().nextInt(20000) / 1000;
    for (final db in [a, b, c]) {
      await ProfileRepository(db).saveArea((lat: lat, lng: lng));
    }
    await FeedRepository(a).publish('Amina', 'Drill to lend');
    final post = (await FeedRepository(b).page()).single;
    final about = ChatAbout('post', post.id, post.text);

    /// Completes when the next change arrives, or fails.
    Future<void> next(Stream<void> changes) =>
        changes.first.timeout(const Duration(seconds: 10));
    final forAmina = amina.changes().asBroadcastStream();
    final forBilal = bilal.changes().asBroadcastStream();
    var carlaHeard = 0;
    final forCarla = carla.changes().asBroadcastStream();
    await Future.wait([next(forAmina), next(forBilal), next(forCarla)]);
    // Two of these can come while the connection gets ready.
    await Future<void>.delayed(const Duration(seconds: 2));
    forCarla.listen((_) => carlaHeard++);

    final id = newId();
    await expectLater(
      bilal.send(id, post.authorId, 'Is it free?'),
      throwsA(Failure.other),
    );
    var heard = next(forAmina);
    final chatId = await bilal.send(
      id,
      post.authorId,
      'Is it free?',
      about: about,
    );
    await heard;
    await bilal.send(id, post.authorId, 'Is it free?', about: about);

    var chat = (await amina.chats()).single;
    expect(
      (chat.id, chat.name, chat.about, chat.last, chat.unread, chat.lastMine),
      (chatId, 'Bilal', 'Drill to lend', 'Is it free?', 1, false),
    );
    expect((await amina.messages(chatId)).single.mine, isFalse);

    heard = next(forBilal);
    await amina.markRead(id);
    await heard;
    chat = (await bilal.chats()).single;
    expect((chat.lastMine, chat.unread), (true, 0));
    final mine = (await bilal.messages(chatId)).single;
    expect(mine.at.isAfter(chat.readAt!), isFalse);

    // Answering needs no item. Then more than a page.
    final person = (await amina.chats()).single.personId;
    for (var i = 0; i < 32; i++) {
      await amina.send(newId(), person, 'Answer $i');
    }
    final page = await bilal.messages(chatId);
    expect(page, hasLength(ChatRepository.pageSize));
    expect(page.last.text, 'Answer 31');
    final older = await bilal.messages(chatId, before: page.first);
    expect(older.map((m) => m.text), ['Is it free?', 'Answer 0', 'Answer 1']);
    expect((await bilal.chats()).single.unread, 32);

    // Carla is a neighbour too, and gets none of it.
    expect(await carla.chats(), isEmpty);
    expect(await carla.messages(chatId), isEmpty);
    expect(carlaHeard, 0);

    await FeedRepository(b).report('conversation', chatId, 'spam');
    await ProfileRepository(a).block(person);
    expect(await bilal.chats(), isEmpty);
    await expectLater(
      bilal.send(newId(), post.authorId, 'Hey', about: about),
      throwsA(Failure.other),
    );
    for (final db in [a, b, c]) {
      await db.dispose();
    }
  }, skip: skipUnlessLocal);
}

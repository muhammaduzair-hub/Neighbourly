import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/data/once.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/core/state/session.dart';
import 'package:neighbourly/features/explore/nearby_store.dart';
import 'package:neighbourly/features/explore/presentation/help_page.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/messages/chat_store.dart';
import 'package:neighbourly/features/messages/data/chat_repository.dart';
import 'package:neighbourly/features/messages/presentation/chat_page.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';
import 'package:neighbourly/features/shell/presentation/home_shell.dart';
import 'package:neighbourly/main.dart';

import 'fake_data.dart';

void main() {
  FakeChats fake() => chatData as FakeChats;
  const ravi = ChatPage(personId: 'uh1', name: 'Ravi Patel');

  Future<void> open(WidgetTester tester, Widget home) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    chatStore.listen(); // again, on the clock of this test
    await tester.pumpWidget(NeighbourlyApp(home: home));
    await tester.pumpAndSettle();
  }

  Future<void> write(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pump();
  }

  Future<void> finish(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  testWidgets('opening a conversation reads it', (tester) async {
    homeTab.value = 3;
    addTearDown(() => homeTab.value = 0);
    await open(tester, const HomeShell());
    expect(chatStore.unread, 3);
    expect(find.text('Shall I bring the ladder over?'), findsOneWidget);
    await tester.tap(find.text('Ravi Patel'));
    await tester.pumpAndSettle();
    expect(find.text('Via “Borrow a 4 m ladder”'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(fake().calls.last, 'markRead r3');
    expect(chatStore.unread, 1);
  });

  testWidgets('messages arrive and get read while it is open', (tester) async {
    await open(tester, ravi);
    fake().receive('uh1', 'r4', 'I am outside');
    await tester.pumpAndSettle();
    expect(find.text('I am outside'), findsOneWidget);
    expect(fake().calls, contains('markRead r4'));
    expect(chatStore.withPerson('uh1')!.unread, 0);

    // In the background it is shown but not read.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    fake().receive('uh1', 'r5', 'Hello?');
    await tester.pumpAndSettle();
    expect(fake().calls, isNot(contains('markRead r5')));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(fake().calls, contains('markRead r5'));
  });

  testWidgets('sending shows at once, then sent, then read', (tester) async {
    await open(tester, ravi);
    final hold = fake().hold = Completer();
    await write(tester, 'Nine is fine');
    expect(find.text('Nine is fine'), findsOneWidget);
    expect(find.text('Sending…'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.text('Sending…'), findsNothing);
    expect(find.text('Nine is fine'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Read')), findsNothing);
    fake().reads['uh1'] = DateTime.now().add(const Duration(seconds: 1));
    fake().changed();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Read')), findsWidgets);
  });

  testWidgets('a failed message comes back and is never sent twice', (
    tester,
  ) async {
    await open(tester, ravi);
    // It did arrive, only the answer was lost.
    final hold = fake().hold = Completer();
    await write(tester, 'On my way');
    fake().failure = Failure.offline;
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not connect'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'On my way'), findsOneWidget);
    await finish(tester);
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('On my way'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'On my way'), findsNothing);
    expect(fake().threads['uh1']!.where((m) => m.mine), hasLength(2));
  });

  testWidgets('leaving before a message fails still tells it', (tester) async {
    await open(tester, HelpPage(help: nearbyStore.helpById('h1')!));
    await tester.tap(find.text('Message'));
    await tester.pumpAndSettle();
    final hold = fake().hold = Completer();
    await write(tester, 'Hello');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    fake().failure = Failure.offline;
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.text('Your message to Ravi was not sent.'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the first message starts a conversation from an item', (
    tester,
  ) async {
    await open(tester, HelpPage(help: nearbyStore.helpById('h3')!));
    await tester.ensureVisible(find.text('Message Tom'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Message Tom'));
    await tester.pumpAndSettle();
    expect(find.text('Write the first message to Tom.'), findsOneWidget);
    expect(find.text('Via “Dog sitter for Friday evening”'), findsOneWidget);
    await write(tester, 'Are you free at 7?');
    await tester.pumpAndSettle();
    await write(tester, 'Or 8?');
    await tester.pumpAndSettle();
    expect(fake().calls, contains('send tom Are you free at 7? help'));
    expect(fake().calls, contains('send tom Or 8? null'));
    expect(chatStore.withPerson('tom')!.last, 'Or 8?');
  });

  testWidgets('earlier messages load in pages', (tester) async {
    fake().threads['uh1'] = [
      for (var i = 0; i < 70; i++)
        ChatMessage(
          id: 'm$i',
          text: 'Message number $i',
          at: DateTime.now().subtract(Duration(seconds: 100 - i)),
        ),
    ];
    await chatStore.load();
    await open(tester, ravi);
    expect(find.text('Message number 69'), findsOneWidget);
    expect(find.text('Message number 39'), findsNothing);
    for (final first in [40, 10]) {
      await tester.ensureVisible(find.text('Load earlier messages'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load earlier messages'));
      await tester.pumpAndSettle();
      expect(fake().calls.last, 'messages uh1 m$first');
    }
    expect(find.text('Message number 0'), findsOneWidget);
    expect(find.text('Load earlier messages'), findsNothing);

    // After a long time offline the new page does not touch what is there.
    fake().threads['uh1'] = [
      ...fake().threads['uh1']!,
      for (var i = 70; i < 120; i++)
        ChatMessage(id: 'm$i', text: 'Message number $i', at: DateTime.now()),
    ];
    fake().changed();
    await tester.pumpAndSettle();
    expect(find.text('Message number 119'), findsOneWidget);
    expect(find.text('Message number 69'), findsNothing);
    expect(find.text('Load earlier messages'), findsOneWidget);
  });

  testWidgets('the keyboard covers neither the field nor the last message', (
    tester,
  ) async {
    fake().threads['uh1'] = [
      for (var i = 0; i < 30; i++)
        ChatMessage(id: 'm$i', text: 'Message number $i', at: DateTime.now()),
    ];
    await chatStore.load();
    await open(tester, ravi);
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byType(TextField));
    expect(field.bottom, lessThan(844 - 336));
    expect(
      tester.getRect(find.text('Message number 29')).bottom,
      lessThan(field.top),
    );
  });

  testWidgets('messages that do not load can be tried again', (tester) async {
    await open(tester, const SizedBox());
    fake().failure = Failure.offline;
    await open(tester, ravi);
    expect(find.text('We couldn’t load the messages.'), findsOneWidget);
    expect(find.text('Send'), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Yes, it is.'), findsOneWidget);
  });

  testWidgets('report and block', (tester) async {
    homeTab.value = 3;
    addTearDown(() => homeTab.value = 0);
    await open(tester, const HomeShell());
    await tester.tap(find.text('Ravi Patel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Conversation options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Harassment'));
    await tester.pumpAndSettle();
    expect((feed as FakeFeed).calls.last, 'report conversation uh1 harassment');
    await finish(tester);
    await tester.tap(find.byTooltip('Conversation options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block Ravi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect((profiles as FakeProfiles).calls, contains('block uh1'));
    expect(chatStore.withPerson('uh1'), isNull);
    expect(find.text('Ravi Patel'), findsNothing);
    await finish(tester);
  });

  testWidgets('an empty inbox leads to neighbours', (tester) async {
    fake().threads.clear();
    await refreshFeed();
    homeTab.value = 3;
    addTearDown(() {
      homeTab.value = 0;
      exploreSegment.value = 0;
    });
    await open(tester, const HomeShell());
    expect(find.text('No conversations yet.'), findsOneWidget);
    await tester.tap(find.text('Find neighbours'));
    await tester.pumpAndSettle();
    expect(find.text('Message'), findsWidgets);
  });

  test(
    'neighbours are listed once, never me, with a request before a post',
    () {
      final list = store.neighbours();
      final ids = list.map((x) => x.personId).toList();
      expect(ids.toSet(), hasLength(ids.length));
      expect(ids, isNot(contains('me')));
      expect(list.firstWhere((x) => x.personId == 'uh1').about.type, 'help');
    },
  );

  test('signing out forgets conversations and stops listening', () async {
    endSession();
    expect(chatStore.items, isEmpty);
    final before = fake().calls.length;
    fake().receive('uh1', 'r9', 'Hi');
    await Future<void>.delayed(Duration.zero);
    expect(fake().calls, hasLength(before));
  });

  test('new message ids are version 4 UUIDs', () {
    expect(
      newId(),
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/core/state/session.dart';
import 'package:neighbourly/features/create/presentation/composer_page.dart';
import 'package:neighbourly/features/events/data/event_repository.dart';
import 'package:neighbourly/features/events/presentation/event_page.dart';
import 'package:neighbourly/features/explore/data/help_repository.dart';
import 'package:neighbourly/features/explore/nearby_store.dart';
import 'package:neighbourly/features/explore/presentation/help_page.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';
import 'package:neighbourly/features/shell/presentation/home_shell.dart';
import 'package:neighbourly/main.dart';

import 'fake_data.dart';

void main() {
  FakeHelp fakeHelp() => helpData as FakeHelp;
  FakeEvents fakeEvents() => eventData as FakeEvents;

  Future<void> open(WidgetTester tester, Widget home) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1600);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(NeighbourlyApp(home: home));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> finish(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  testWidgets('an offer keeps its text until it is sent', (tester) async {
    await open(tester, HelpPage(help: nearbyStore.helpById('h1')!));
    expect(find.text('Responses (1)'), findsOneWidget);
    await tap(tester, find.text('I can help'));
    await tester.enterText(find.byType(TextField), 'I have a 5 m one');
    await tester.pump();
    fakeHelp().failure = Failure.offline;
    await tap(tester, find.text('Send offer'));
    expect(find.textContaining('Could not connect'), findsOneWidget);
    await finish(tester);

    await tap(tester, find.text('I can help'));
    await tap(tester, find.text('Send offer'));
    expect(fakeHelp().calls, contains('offer h1 I have a 5 m one'));
    expect(find.text('Responses (2)'), findsOneWidget);
    expect(find.text('I can help'), findsNothing);
    await finish(tester);

    await tap(tester, find.text('Take back my offer'));
    await tap(tester, find.text('Take back my offer').last);
    expect(find.text('Responses (1)'), findsOneWidget);
    expect(find.text('I can help'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the author chooses, resolves and thanks', (tester) async {
    await open(tester, HelpPage(help: nearbyStore.helpById('h3')!));
    await tap(tester, find.text('Choose helper').first);
    await tester.enterText(find.byType(TextField), ' Elm Rd 5 ');
    await tap(tester, find.text('Choose helper').last);
    expect(fakeHelp().calls, contains('choose h3 ravi Elm Rd 5'));
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('Choose helper'), findsNothing);
    await finish(tester);

    await tap(tester, find.text('Mark resolved'));
    expect(find.text('Resolved'), findsOneWidget);
    await finish(tester);
    await tap(tester, find.text('Thank Ravi'));
    expect(find.text('Resolved · thanks sent'), findsOneWidget);
    expect(find.text('Thank Ravi'), findsNothing);
    await finish(tester);
    expect(store.nearby().where((x) => x.help?.id == 'h3'), isEmpty);
  });

  testWidgets('the chosen helper sees the address', (tester) async {
    fakeHelp().chooseMe('h1', 'Oak St 9');
    await open(tester, HelpPage(help: nearbyStore.helpById('h1')!));
    expect(find.textContaining('Address: Oak St 9'), findsOneWidget);
  });

  testWidgets('a request that is gone says so; the own one can be deleted', (
    tester,
  ) async {
    final h1 = nearbyStore.helpById('h1')!;
    fakeHelp().rows.remove('h1');
    await open(tester, HelpPage(help: h1));
    expect(find.text('This is no longer available.'), findsOneWidget);
    expect(find.text('I can help'), findsNothing);

    await open(tester, const HomeShell());
    homeTab.value = 1;
    exploreSegment.value = 1;
    await tester.pumpAndSettle();
    await tap(tester, find.text('Dog sitter for Friday evening'));
    await tap(tester, find.byTooltip('Delete request'));
    await tap(tester, find.text('Delete'));
    expect(fakeHelp().calls, contains('delete h3'));
    expect(find.text('Dog sitter for Friday evening'), findsNothing);
    await finish(tester);
  });

  testWidgets('report and block from a request', (tester) async {
    await open(tester, const HomeShell());
    homeTab.value = 1;
    exploreSegment.value = 1;
    await tester.pumpAndSettle();
    await tap(tester, find.textContaining('Borrow a 4 m ladder'));
    await tap(tester, find.byTooltip('More options'));
    await tap(tester, find.text('Report'));
    await tap(tester, find.text('Harassment'));
    expect((feed as FakeFeed).calls.last, 'report help h1 harassment');
    await finish(tester);
    await tap(tester, find.byTooltip('More options'));
    await tap(tester, find.text('Block Ravi'));
    (helpData as FakeHelp).rows.remove('h1'); // the server hides it
    await tap(tester, find.text('Block'));
    expect((profiles as FakeProfiles).calls, contains('block uh1'));
    expect(find.textContaining('Borrow a 4 m ladder'), findsNothing);
    await finish(tester);
  });

  testWidgets('join, leave and ask on an event', (tester) async {
    await open(tester, EventPage(event: nearbyStore.eventById('e1')!));
    expect(find.textContaining('River Rd 5'), findsNothing);
    await tap(tester, find.text('RSVP · I’m going'));
    expect(find.text('You are going.'), findsOneWidget);
    expect(find.text('15 going'), findsOneWidget);
    expect(find.textContaining('River Rd 5'), findsOneWidget);
    await finish(tester);

    fakeEvents().failure = Failure.offline;
    await tap(tester, find.text('Cancel RSVP'));
    expect(find.text('15 going'), findsOneWidget);
    await finish(tester);
    await tap(tester, find.text('Cancel RSVP'));
    expect(find.text('14 going'), findsOneWidget);
    await finish(tester);

    await tester.enterText(find.byType(TextField), 'What to bring?');
    await tester.pump();
    await tap(tester, find.text('Post'));
    expect(fakeEvents().calls.last, 'addComment e1 What to bring?');
    expect(find.textContaining('What to bring?'), findsOneWidget);
    await tap(tester, find.byTooltip('Delete comment').first);
    expect(fakeEvents().calls.last, 'deleteComment c2');
    await finish(tester);
  });

  testWidgets('a full event has a waitlist', (tester) async {
    await open(tester, EventPage(event: nearbyStore.eventById('e2')!));
    await tap(tester, find.text('Join waitlist'));
    await tap(tester, find.text('Join waitlist'));
    expect(find.textContaining('You are #1 on the waitlist'), findsOneWidget);
    await finish(tester);
    await tap(tester, find.text('Leave waitlist'));
    expect(find.textContaining('This event is full'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('losing the race for the last place leads to the waitlist', (
    tester,
  ) async {
    await open(tester, EventPage(event: nearbyStore.eventById('e1')!));
    fakeEvents().set('e1', going: 20);
    await tap(tester, find.text('RSVP · I’m going'));
    expect(find.text('You are on the waitlist.'), findsOneWidget);
    expect(find.text('View waitlist'), findsOneWidget);
    expect(find.textContaining('River Rd 5'), findsNothing);
    await finish(tester);
  });

  testWidgets('the host edits, posts and cancels', (tester) async {
    await open(tester, EventPage(event: nearbyStore.eventById('e3')!));
    expect(find.text('Cancel RSVP'), findsNothing);
    await tap(tester, find.text('Organiser tools'));
    await tester.enterText(find.byType(TextField).at(3), '1');
    await tap(tester, find.text('Save event'));
    expect(find.textContaining('limit (2 to 1000)'), findsOneWidget);
    await finish(tester);
    await tester.enterText(find.byType(TextField).at(3), '12');
    await tap(tester, find.text('Save event'));
    expect(
      fakeEvents().calls,
      contains('edit e3 Quiz night|Riverside gate|River Rd 5|12'),
    );
    await finish(tester);

    await tester.enterText(find.byType(TextField).last, 'Bring a pen');
    await tap(tester, find.text('Post to discussion'));
    expect(fakeEvents().calls, contains('addComment e3 Bring a pen'));
    await finish(tester);

    await tap(tester, find.text('Cancel event'));
    await tap(tester, find.text('Cancel event').last);
    expect(find.text('Event cancelled.'), findsOneWidget);
    await finish(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('This event is cancelled.'), findsOneWidget);
    expect(store.nearby().where((x) => x.event?.id == 'e3'), isEmpty);
  });

  testWidgets('asking for help publishes and shows it first', (tester) async {
    await open(tester, const ComposerPage(type: ComposeType.help));
    await tester.enterText(find.byType(TextField).at(0), 'Fix a tap');
    await tester.enterText(find.byType(TextField).at(1), 'It drips');
    await tap(tester, find.text('Choose…'));
    await tap(tester, find.text('Household help'));
    await tap(tester, find.text('Publish'));
    expect(
      fakeHelp().calls,
      contains('ask Fix a tap|Household help|It drips|[]'),
    );
    expect(nearbyStore.help.first.title, 'Fix a tap');
    await finish(tester);
  });

  testWidgets('without an area nothing can be published or listed', (
    tester,
  ) async {
    store.update(() => store.hasArea = false);
    nearbyStore.clear();
    await open(tester, const ComposerPage(type: ComposeType.event));
    expect(find.textContaining('description, area'), findsOneWidget);
    await open(tester, const HomeShell());
    homeTab.value = 1;
    exploreSegment.value = 2;
    await tester.pumpAndSettle();
    expect(find.text('Share my area'), findsWidgets);
  });

  testWidgets('Explore says when loading failed and tries again', (
    tester,
  ) async {
    nearbyStore.clear();
    fakeEvents().failure = Failure.offline;
    await refreshFeed();
    await open(tester, const HomeShell());
    homeTab.value = 1;
    exploreSegment.value = 2;
    await tester.pumpAndSettle();
    expect(find.text('We couldn’t load this list.'), findsOneWidget);
    await tap(tester, find.text('Try again').last);
    expect(find.text('Sunday walking group'), findsWidgets);
  });

  test('hiding my name on events goes back when it is not saved', () async {
    await toggleSetting('showEvents');
    expect(store.flags['showEvents'], isFalse);
    (profiles as FakeProfiles).failure = Failure.offline;
    await expectLater(toggleSetting('showEvents'), throwsA(Failure.offline));
    expect(store.flags['showEvents'], isFalse);
  });

  test('joined events stay when they are outside the radius', () {
    radiusKm.value = 1;
    expect(store.nearbyEvents().map((e) => e.id), ['e3']);
    fakeEvents().set('e1', place: 2);
    return nearbyStore.load().then((_) {
      expect(store.nearbyEvents().map((e) => e.id), ['e1', 'e3']);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/core/state/session.dart';
import 'package:neighbourly/features/events/data/event_repository.dart';
import 'package:neighbourly/features/events/presentation/event_page.dart';
import 'package:neighbourly/features/explore/nearby_store.dart';
import 'package:neighbourly/features/explore/presentation/help_page.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/feed/presentation/post_page.dart';
import 'package:neighbourly/features/messages/activity_store.dart';
import 'package:neighbourly/features/messages/data/activity_repository.dart';
import 'package:neighbourly/features/shell/presentation/home_shell.dart';
import 'package:neighbourly/l10n/app_localizations_en.dart';
import 'package:neighbourly/l10n/l10n.dart';
import 'package:neighbourly/main.dart';

import 'fake_data.dart';

void main() {
  FakeActivity fake() => activityData as FakeActivity;

  Future<void> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    activityStore.listen(); // again, on the clock of this test
    homeTab.value = 3;
    addTearDown(() => homeTab.value = 0);
    await tester.pumpWidget(const NeighbourlyApp(home: HomeShell()));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Activity'));
    await tester.pumpAndSettle();
  }

  Future<void> finish(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  const offer =
      'Ravi Patel offered to help with “Dog sitter for Friday evening”.';
  const comment = 'Ravi Patel commented on “Free plant pots”.';

  testWidgets('opening one shows the item and reads only that one', (
    tester,
  ) async {
    await open(tester);
    // Three unread messages and two of these.
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('5')),
      findsOneWidget,
    );
    expect(find.text('2 unread'), findsOneWidget);
    expect(
      find.text('“Sunday walking group” has a new time or place.'),
      findsOneWidget,
    );

    await tester.tap(find.text(offer));
    await tester.pumpAndSettle();
    expect(find.byType(HelpPage), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Activity (1)'), findsOneWidget);
    expect(fake().calls, contains('markRead a1'));

    // A post that is not among the loaded ones.
    await tester.tap(find.text(comment));
    await tester.pumpAndSettle();
    expect(find.byType(PostPage), findsOneWidget);
    expect((feed as FakeFeed).calls, contains('one p9'));
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Activity'), findsOneWidget);

    await tester.tap(find.textContaining('joined “Quiz night”'));
    await tester.pumpAndSettle();
    expect(find.byType(EventPage), findsOneWidget);
  });

  testWidgets('mark all read leaves what came later', (tester) async {
    await open(tester);
    // Written while the list was on screen, and not shown yet.
    fake().rows = [
      FakeActivity.row('a0', 'joined', 'event', 'e3', 'Quiz night', 0),
      ...fake().rows,
    ];
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(find.text('All caught up.'), findsOneWidget);
    expect(find.text('1 unread'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a failure brings the unread ones back', (tester) async {
    await open(tester);
    fake().failure = Failure.offline;
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not connect'), findsOneWidget);
    expect(find.text('2 unread'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('something new arrives by itself', (tester) async {
    await open(tester);
    fake().happened(
      FakeActivity.row(
        'a5',
        'place',
        'event',
        'e2',
        'Potluck dinner',
        0,
        who: null,
        mine: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('You now have a place at “Potluck dinner”.'),
      findsOneWidget,
    );
    expect(find.text('3 unread'), findsOneWidget);
  });

  testWidgets('an item that is gone says so', (tester) async {
    fake().rows = [
      FakeActivity.row('a6', 'comment', 'post', 'gone', 'Old post', 1),
    ];
    await activityStore.load();
    await open(tester);
    await tester.tap(find.textContaining('Old post'));
    await tester.pumpAndSettle();
    expect(find.text('This is no longer available.'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('empty, and a list that does not load', (tester) async {
    fake().rows = [];
    endSession();
    fake().failure = Failure.offline;
    await startSession();
    await open(tester);
    expect(find.text('We couldn’t load this list.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing yet.'), findsOneWidget);
  });

  test('every kind has its own words', () {
    final l10n = AppLocalizationsEn();
    String say(String kind, {bool mine = true}) => l10n.activityText(
      FakeActivity.row('x', kind, 'event', 'e', 'Big\ndinner', 0, mine: mine),
    );
    final said = {
      for (final k in [
        'comment',
        'offer',
        'chosen',
        'thanked',
        'joined',
        'place',
        'changed',
        'cancelled',
      ])
        say(k),
      say('comment', mine: false),
    };
    expect(said, hasLength(9));
    expect(said, everyElement(contains('“Big dinner”')));
  });

  test('an event that is over is not listed among the nearby ones', () {
    nearbyStore.events = [
      for (final hours in [2, 4])
        NearbyEvent(
          id: '$hours',
          hostId: 'u',
          host: 'Ravi',
          title: 'T',
          text: 'T',
          area: 'A',
          at: DateTime.now().subtract(Duration(hours: hours)),
          limit: 5,
          place: 1,
        ),
    ];
    expect(store.nearbyEvents().map((e) => e.id), ['2']);
  });

  test('signing out forgets it', () async {
    endSession();
    expect(activityStore.items, isEmpty);
    final before = fake().calls.length;
    fake().happened(fake().rows.first);
    await Future<void>.delayed(Duration.zero);
    expect(fake().calls, hasLength(before));
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/data/area.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/share.dart';
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/core/state/session.dart';
import 'package:neighbourly/features/create/presentation/composer_page.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/feed/feed_store.dart';
import 'package:neighbourly/features/feed/presentation/post_page.dart';
import 'package:neighbourly/features/feed/presentation/saved_page.dart';
import 'package:neighbourly/features/onboarding/presentation/onboarding_page.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';
import 'package:neighbourly/features/profile/presentation/settings_pages.dart';
import 'package:neighbourly/features/shell/presentation/home_shell.dart';
import 'package:neighbourly/main.dart';

import 'fake_data.dart';

void main() {
  FakeFeed fakeFeed() => feed as FakeFeed;
  FakeProfiles fakeProfiles() => profiles as FakeProfiles;

  Future<void> open(
    WidgetTester tester, [
    Widget home = const HomeShell(),
  ]) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 2600);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    homeTab.value = 0;
    await tester.pumpWidget(NeighbourlyApp(home: home));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Lets toasts finish.
  Future<void> finish(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  Finder options(String who) =>
      find.bySemanticsLabel("More options for $who's post");

  testWidgets('a like that fails goes back', (tester) async {
    await open(tester);
    final post = feedStore.posts.first;
    await tap(tester, find.bySemanticsLabel('Like').first);
    expect((post.liked, post.likes), (true, 13));
    expect(fakeFeed().calls.last, 'like p3 true');

    fakeFeed().failure = Failure.offline;
    await tap(tester, find.bySemanticsLabel('Like').first);
    expect((post.liked, post.likes), (true, 13));
    expect(find.textContaining('Could not connect'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('saving, sharing and muting from the menu', (tester) async {
    final shared = <String?>[];
    final old = share;
    addTearDown(() => share = old);
    share = (_, {text, file}) async => shared.add(text);
    await open(tester);

    await tap(tester, options('Tom Walsh'));
    await tap(tester, find.text('Save post'));
    expect(fakeFeed().calls.last, 'save p3 true');
    expect(feedStore.posts.first.saved, isTrue);
    await finish(tester);
    await tap(tester, options('Tom Walsh'));
    fakeFeed().failure = Failure.offline;
    await tap(tester, find.text('Remove from saved'));
    expect(feedStore.posts.first.saved, isTrue);
    await finish(tester);

    await tap(tester, options('Tom Walsh'));
    await tap(tester, find.text('Share post'));
    expect(shared.single, contains('The electrician on Elm Rd was quick.'));
    expect(shared.single, isNot(contains('Tom')));

    await tap(tester, options('Tom Walsh'));
    await tap(tester, find.text('Mute Tom'));
    await tap(tester, find.text('8 hours'));
    expect(fakeProfiles().calls.last, 'mute u3 8');
    expect(store.muted, {'u3': 'Tom Walsh'});
    await finish(tester);

    await open(tester, const BlockedPage());
    await tap(tester, find.text('Unmute'));
    expect(fakeProfiles().calls.last, 'unmute u3');
    expect(store.muted, isEmpty);
    await finish(tester);
  });

  testWidgets('saved posts', (tester) async {
    await open(tester, const SavedPage());
    expect(find.textContaining('Tom Walsh'), findsOneWidget);
    await tap(tester, options('Tom Walsh'));
    await tap(tester, find.text('Remove from saved'));
    expect(find.textContaining('Tom Walsh'), findsNothing);
    expect(find.textContaining('Nothing saved yet'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a feed that cannot load offers to try again', (tester) async {
    endSession();
    fakeProfiles().failure = Failure.offline;
    await startSession();
    await open(tester);
    expect(find.text('We couldn’t load posts.'), findsOneWidget);
    await tap(tester, find.text('Try again'));
    expect(find.text('We couldn’t load posts.'), findsNothing);
    expect(feedStore.posts, hasLength(3));
    expect(store.hood, 'Maple Park');
  });

  testWidgets('a post waits for the area, and survives a failure', (
    tester,
  ) async {
    endSession();
    fakeProfiles().hasArea = false;
    fakeFeed().posts.clear();
    await startSession();
    await open(tester);
    expect(find.text('Share my area'), findsOneWidget);

    await open(tester, const ComposerPage(type: ComposeType.post));
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pump();
    expect(find.text('To publish, still add: area.'), findsOneWidget);

    addTearDown(() => readArea = () => throw AreaProblem.denied);
    readArea = () => throw AreaProblem.denied;
    await tap(tester, find.text('Share my area'));
    expect(find.textContaining('may not use your location'), findsOneWidget);
    expect(store.hasArea, isFalse);
    await finish(tester);

    readArea = () async => (lat: 31.52, lng: 74.359);
    await tap(tester, find.text('Share my area'));
    expect(fakeProfiles().calls, contains('saveArea 31.52 74.359'));
    expect(find.text('Share my area'), findsNothing);

    fakeFeed().failure = Failure.offline;
    await tap(tester, find.text('Publish'));
    expect(find.text('Hello'), findsOneWidget);
    expect(feedStore.posts, isEmpty);
    await tap(tester, find.text('Publish'));
    expect(feedStore.posts.single.text, 'Hello');
    await finish(tester);
  });

  testWidgets('own posts can be edited and deleted, others reported', (
    tester,
  ) async {
    await feedStore.publish('Amina Khan', 'Lost cat');
    await open(tester);
    await tap(tester, options('Amina Khan'));
    expect(find.text('Report post'), findsNothing);
    await tap(tester, find.text('Edit post'));
    await tester.enterText(find.byType(TextField), 'Found cat');
    await tester.pump();
    await tap(tester, find.text('Save'));
    expect(fakeFeed().calls.last, 'edit new Found cat');
    expect(find.textContaining('Edited'), findsOneWidget);
    await finish(tester);

    await tap(tester, options('Amina Khan'));
    await tap(tester, find.text('Delete post'));
    await tap(tester, find.text('Delete'));
    expect(fakeFeed().calls.last, 'delete new');
    expect(find.text('Found cat'), findsNothing);
    expect(find.text('Post deleted.'), findsOneWidget);
    await finish(tester);

    await tap(tester, options('Tom Walsh'));
    expect(find.text('Edit post'), findsNothing);
    expect(find.text('Delete post'), findsNothing);
    await tap(tester, find.text('Report post'));
    await tap(tester, find.text('Harassment'));
    expect(fakeFeed().calls.last, 'report post p3 harassment');
    await finish(tester);

    await tap(tester, options('Tom Walsh'));
    await tap(tester, find.text('Block Tom'));
    await tap(tester, find.text('Block'));
    expect(fakeProfiles().calls.last, 'block u3');
    expect(store.blocked, {'u3': 'Tom Walsh'});
    expect(options('Tom Walsh'), findsNothing);
    await finish(tester);
  });

  testWidgets('a comment that fails comes back into the field', (tester) async {
    await open(tester, PostPage(post: feedStore.posts.first));
    fakeFeed().failure = Failure.offline;
    await tester.enterText(find.byType(TextField), 'Thanks');
    await tap(tester, find.text('Post').last);
    expect(find.widgetWithText(TextField, 'Thanks'), findsOneWidget);
    expect(feedStore.posts.first.comments, 0);
    await finish(tester);

    await tap(tester, find.text('Post').last);
    expect(feedStore.posts.first.comments, 1);
    await tap(tester, find.byTooltip('Delete comment'));
    expect(fakeFeed().calls.last, 'deleteComment cThanks');
    expect(feedStore.posts.first.comments, 0);
    await finish(tester);
  });

  testWidgets('the radius is saved once, after it rests', (tester) async {
    await open(tester);
    // Set up outside the test's clock, so the timer belongs to this one.
    await startSession();
    radiusKm.value = 6;
    await tester.pump(const Duration(milliseconds: 300));
    radiusKm.value = 9;
    await tester.pump(const Duration(milliseconds: 600));
    expect(fakeProfiles().calls.where((c) => c.startsWith('saveRadius')), [
      'saveRadius 9',
    ]);
    expect(fakeFeed().calls.last, 'page null');
  });

  testWidgets('the tour saves the profile and keeps what is left empty', (
    tester,
  ) async {
    await open(tester, const OnboardingPage(step: 1));
    await tester.enterText(find.byType(TextField).at(0), 'Amina K');
    await tester.enterText(find.byType(TextField).at(1), '');
    await tap(tester, find.text('Continue'));
    expect(
      fakeProfiles().calls.last,
      'save Amina K|Dog walker, gardener, and always up for a Sunday cricket '
      'match.|Lahore|Maple Park',
    );
    expect(store.name, 'Amina K');
  });

  test('an answer for the last account is dropped', () async {
    final late = startSession();
    endSession();
    await late;
    expect(store.name, '');
    expect(feedStore.posts, isEmpty);
  });
}

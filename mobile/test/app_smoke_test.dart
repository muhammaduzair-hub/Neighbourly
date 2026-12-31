import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/mock/mock_data.dart';
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/features/orders/presentation/order_page.dart';
import 'package:neighbourly/features/shell/presentation/home_shell.dart';
import 'package:neighbourly/main.dart';

void main() {
  void phone(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  /// Success page holds for 1.4 s, then fades into the next screen.
  Future<void> passDone(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
  }

  Future<void> welcome(WidgetTester tester) async {
    phone(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    homeTab.value = 0;
    await tester.pumpWidget(const NeighbourlyApp());
    await tester.pumpAndSettle();
  }

  testWidgets('sign in checks the form, then create opens the composer', (
    tester,
  ) async {
    await welcome(tester);
    await tap(tester, 'I already have an account');
    expect(find.text('Welcome back'), findsOneWidget);

    await tap(tester, 'Sign in');
    expect(find.textContaining('Enter a valid email'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'a@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'long enough');
    await tap(tester, 'Sign in');
    await passDone(tester);

    await tester.tap(find.bySemanticsLabel('Create'));
    await tester.pumpAndSettle();
    await tap(tester, 'Post an update');
    expect(find.text('To publish, still add: text.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Hello neighbours');
    await tester.pump();
    await tap(tester, 'Publish');
    expect(store.posts.first.text, 'Hello neighbours');
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a new comment is counted on the post and on Home', (
    tester,
  ) async {
    phone(tester);
    homeTab.value = 0;
    await tester.pumpWidget(const NeighbourlyApp(home: HomeShell()));
    await tester.pumpAndSettle();
    final post = store.posts.firstWhere((p) => p.who == 'Tom Walsh');
    expect(post.comments, isEmpty);
    expect(find.bySemanticsLabel('1 comment'), findsNWidgets(2));

    await tap(tester, post.text);
    expect(find.textContaining('No comments yet'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Thanks, saved the number');
    await tester.pump();
    await tap(tester, 'Post');
    expect(find.textContaining('Thanks, saved the number'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('1 comment'), findsNWidgets(3));
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('sign up verifies the code and ends on Home', (tester) async {
    await welcome(tester);
    await tap(tester, 'Create account');
    for (final (i, t) in ['Amina', 'a@example.com', 'Maple2026x'].indexed) {
      await tester.enterText(find.byType(TextField).at(i), t);
    }
    await tester.pump();
    await tap(tester, 'I agree to the Terms and the Community Guidelines.');
    await tap(tester, 'Create account');

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode!.hasFocus, isTrue);
    // The last digit submits: a wrong code shows an error and starts over.
    Future<void> enterCode(String code) async {
      await tester.enterText(find.byType(TextField), code);
      await tester.pumpAndSettle();
    }

    await enterCode('111111');
    expect(find.textContaining('That code is not right'), findsOneWidget);
    expect(field.controller!.text, isEmpty);
    expect(field.focusNode!.hasFocus, isTrue);

    await enterCode('123456');
    expect(find.text('Email verified'), findsOneWidget);
    await passDone(tester);

    expect(find.text('Your neighbourhood, connected.'), findsOneWidget);
    for (final t in ['Get started', 'Continue', 'Continue', 'Finish']) {
      await tap(tester, t);
    }
    expect(find.bySemanticsLabel('Create'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('order goes from quote to accepted, then cancelled', (
    tester,
  ) async {
    phone(tester);
    store.setOrder(OrderStatus.quoted);
    await tester.pumpWidget(const NeighbourlyApp(home: OrderPage()));
    await tap(tester, 'Review quote');
    await tap(tester, 'Accept Rs 4,500');
    expect(store.order.status, OrderStatus.accepted);
    await tester.pump(const Duration(seconds: 5));
    await tap(tester, 'Cancel');
    await tap(tester, 'Cancel request');
    expect(store.order.status, OrderStatus.cancelled);
    await tester.pump(const Duration(seconds: 5));
  });

  test('a full event cannot be joined', () {
    final full = store.events.firstWhere((e) => e.full && !e.rsvp);
    expect(store.toggleRsvp(full), isFalse);
    expect(full.rsvp, isFalse);
  });
}

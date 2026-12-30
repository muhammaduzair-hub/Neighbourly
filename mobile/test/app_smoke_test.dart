import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/main.dart';

void main() {
  testWidgets('welcome opens sign in', (tester) async {
    await tester.pumpWidget(const NeighbourlyApp());
    expect(find.text('CREATE ACCOUNT'), findsOneWidget);

    await tester.tap(find.text('I ALREADY HAVE AN ACCOUNT'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('sign in opens home shell; create opens the chooser', (
    tester,
  ) async {
    await tester.pumpWidget(const NeighbourlyApp());
    await tester.tap(find.text('I ALREADY HAVE AN ACCOUNT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SIGN IN'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationDestination), findsNWidgets(5));
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CHOOSE WHAT TO CREATE'));
    await tester.pumpAndSettle();
    expect(find.text('Ask for help'), findsOneWidget);
  });

  testWidgets('onboarding steps through to the feed', (tester) async {
    await tester.pumpWidget(const NeighbourlyApp());
    await tester.tap(find.text('CREATE ACCOUNT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUE'));
    await tester.pumpAndSettle();

    expect(find.text('Your neighbourhood, connected.'), findsOneWidget);
    await tester.tap(find.text('GET STARTED'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FINISH'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDestination), findsNWidgets(5));
  });
}

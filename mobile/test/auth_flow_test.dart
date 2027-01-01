import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/features/auth/data/auth_repository.dart';
import 'package:neighbourly/features/auth/presentation/auth_pages.dart';
import 'package:neighbourly/features/shell/presentation/home_shell.dart';
import 'package:neighbourly/main.dart';

import 'fake_auth.dart';

void main() {
  late FakeAuth fake;

  Future<void> open(WidgetTester tester, Widget home) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    auth = fake = FakeAuth();
    await tester.pumpWidget(NeighbourlyApp(home: home));
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).at(0), ' a@example.com ');
    await tester.enterText(find.byType(TextField).at(1), 'long enough');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
  }

  /// From the forgotten password to the page for a new one.
  Future<void> reset(WidgetTester tester) async {
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'a@example.com');
    fake.failure = AuthFailure.noAccount;
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No account uses this email'), findsOneWidget);
    expect(find.byType(OtpPage), findsNothing);
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '000000');
    await tester.pumpAndSettle();
    expect(find.textContaining('That code is not right'), findsOneWidget);
    await tester.enterText(find.byType(TextField), FakeAuth.code);
    await tester.pumpAndSettle();
    expect(find.byType(ResetPage), findsOneWidget);
    expect(fake.signedIn, isFalse);
  }

  /// Lets toasts finish.
  Future<void> finish(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  testWidgets('a failed sign-in stays on the form and says why', (
    tester,
  ) async {
    await open(tester, const SignInPage());
    for (final (failure, text) in [
      (AuthFailure.wrongCredentials, 'do not match an account'),
      (AuthFailure.tooManyAttempts, 'Too many attempts'),
      (AuthFailure.offline, 'Could not connect'),
    ]) {
      fake.failure = failure;
      await signIn(tester);
      expect(find.textContaining(text), findsOneWidget);
      expect(find.byType(SignInPage), findsOneWidget);
    }
    expect(fake.calls, everyElement('signIn a@example.com'));
  });

  testWidgets('an unverified account gets a new code', (tester) async {
    await open(tester, const SignInPage());
    fake.failure = AuthFailure.emailNotConfirmed;
    await signIn(tester);
    expect(find.byType(OtpPage), findsOneWidget);
    expect(fake.calls.last, 'resendCode a@example.com');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a reset code opens the form, then asks to sign in', (
    tester,
  ) async {
    await open(tester, const SignInPage());
    await reset(tester);

    for (final i in [0, 1]) {
      await tester.enterText(find.byType(TextField).at(i), 'Maple2026x');
    }
    await tester.pump();
    await tester.tap(find.text('Save new password'));
    await tester.pumpAndSettle();
    expect(find.text('Password updated'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(find.byType(SignInPage), findsOneWidget);
    expect(fake.calls, contains('updatePassword'));
    await finish(tester);
  });

  testWidgets('leaving the reset form ends what the code allowed', (
    tester,
  ) async {
    await open(tester, const SignInPage());
    await reset(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPage), findsOneWidget);
    expect(fake.signedIn, isFalse);
    expect(fake.calls.last, 'forgetCode');
  });

  testWidgets('a session ended elsewhere returns to Welcome', (tester) async {
    await open(tester, const HomeShell());
    fake.sessionSink.add(null);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);
    expect(find.textContaining('You were signed out'), findsOneWidget);
    await finish(tester);
  });
}

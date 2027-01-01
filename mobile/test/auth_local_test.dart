import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import 'local_supabase.dart';

/// The real sign-up, sign-in and reset flow, see local_supabase.dart.
void main() {
  test('sign up, verify, sign in and reset the password', () async {
    HttpOverrides.global = null; // flutter_test blocks the network
    final email = newEmail();
    final phone = testAuth();
    var ended = 0;
    phone.sessionEnded.listen((_) => ended++);

    await phone.signUp('Amina', email, 'Maple2026x');
    expect(phone.signedIn, isFalse);
    await expectLater(
      phone.signIn(email, 'Maple2026x'),
      throwsA(AuthFailure.emailNotConfirmed),
    );
    await expectLater(
      phone.verifyCode(email, '000000', password: 'Maple2026x'),
      throwsA(AuthFailure.wrongCode),
    );
    await phone.verifyCode(
      email,
      await codeFor(email),
      name: 'Amina',
      password: 'Maple2026x',
    );
    expect(phone.signedIn, isTrue);
    expect(phone.name, 'Amina');

    await phone.signOut();
    expect(phone.signedIn, isFalse);
    await expectLater(
      phone.signUp('Amina', email, 'Maple2026x'),
      throwsA(AuthFailure.emailTaken),
    );
    await expectLater(
      phone.signIn(email, 'wrong password'),
      throwsA(AuthFailure.wrongCredentials),
    );

    final tabletClient = testAuthClient();
    final tablet = testAuth(tabletClient);
    await tablet.signIn(email, 'Maple2026x');

    await expectLater(
      phone.sendResetCode(newEmail()),
      throwsA(AuthFailure.noAccount),
    );
    await phone.sendResetCode(email);
    final code = await codeFor(
      email,
      subject: 'Reset your Neighbourly password',
    );
    await expectLater(
      phone.verifyResetCode(email, code == '000000' ? '000001' : '000000'),
      throwsA(AuthFailure.wrongCode),
    );
    await phone.verifyResetCode(email, code);
    expect(phone.signedIn, isFalse);
    await expectLater(
      phone.updatePassword('Maple2026x'),
      throwsA(AuthFailure.samePassword),
    );
    await phone.updatePassword('Cedar2027y');
    expect(phone.signedIn, isFalse);

    // The other device is signed out, the old password and code are dead.
    await expectLater(
      tabletClient.refreshSession(),
      throwsA(isA<AuthException>()),
    );
    await expectLater(
      phone.signIn(email, 'Maple2026x'),
      throwsA(AuthFailure.wrongCredentials),
    );
    await expectLater(
      phone.verifyResetCode(email, code),
      throwsA(AuthFailure.wrongCode),
    );
    await phone.signIn(email, 'Cedar2027y');
    expect(phone.signedIn, isTrue);
    expect(ended, 0);
  }, skip: skipUnlessLocal);

  test('an unreachable server reads as offline', () async {
    HttpOverrides.global = null;
    final repository = testAuth(testAuthClient('http://127.0.0.1:1'));
    await expectLater(
      repository.signIn('a@example.com', 'Maple2026x'),
      throwsA(AuthFailure.offline),
    );
  });
}

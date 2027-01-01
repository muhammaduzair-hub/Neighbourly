import 'dart:async';

import 'package:neighbourly/features/auth/data/auth_repository.dart';

/// Signs anyone in. The next call fails with [failure] when it is set.
class FakeAuth implements AuthRepository {
  static const code = '123456';

  final sessionSink = StreamController<void>.broadcast();
  final calls = <String>[];
  AuthFailure? failure;

  @override
  bool signedIn = false;
  @override
  String? name;
  @override
  Stream<void> get sessionEnded => sessionSink.stream;

  Future<void> _call(String name) async {
    calls.add(name);
    final f = failure;
    failure = null;
    if (f != null) throw f;
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _call('signIn $email');
    signedIn = true;
  }

  @override
  Future<void> signUp(String name, String email, String password) async {
    await _call('signUp $email');
    this.name = name;
  }

  @override
  Future<void> verifyCode(
    String email,
    String code, {
    required String password,
    String? name,
  }) async {
    await _call('verifyCode $email|$name|$password');
    if (code != FakeAuth.code) throw AuthFailure.wrongCode;
    signedIn = true;
  }

  @override
  Future<void> resendCode(String email) => _call('resendCode $email');

  @override
  Future<void> sendResetCode(String email) => _call('sendResetCode $email');

  @override
  Future<void> verifyResetCode(String email, String code) async {
    await _call('verifyResetCode $email');
    if (code != FakeAuth.code) throw AuthFailure.wrongCode;
  }

  @override
  Future<void> forgetCode() async => calls.add('forgetCode');

  @override
  Future<void> updatePassword(String password) => _call('updatePassword');

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    signedIn = false;
  }
}

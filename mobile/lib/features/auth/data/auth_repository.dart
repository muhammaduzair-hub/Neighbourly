import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Why an auth call failed, in terms the screens can explain.
enum AuthFailure implements Exception {
  wrongCredentials,
  emailNotConfirmed,
  emailTaken,
  noAccount,
  wrongCode,
  samePassword,
  weakPassword,
  tooManyAttempts,

  /// What a code from an email allowed is over.
  sessionOver,
  offline,
  unknown;

  static AuthFailure from(AuthException e) => switch (e) {
    AuthRetryableFetchException() => offline,
    AuthSessionMissingException() => sessionOver,
    _ => switch (e.code) {
      'invalid_credentials' => wrongCredentials,
      'email_not_confirmed' => emailNotConfirmed,
      'user_already_exists' || 'email_exists' => emailTaken,
      // Supabase's answer when a code must not create an account.
      'otp_disabled' => noAccount,
      // Supabase does not say whether a code was wrong or too old.
      'otp_expired' => wrongCode,
      'bad_jwt' ||
      'invalid_jwt' ||
      'session_expired' ||
      'session_not_found' => sessionOver,
      'same_password' => samePassword,
      'weak_password' => weakPassword,
      'over_request_rate_limit' ||
      'over_email_send_rate_limit' => tooManyAttempts,
      _ => e.statusCode == '429' ? tooManyAttempts : unknown,
    },
  };
}

/// Set by initBackend. Tests put a fake here.
late AuthRepository auth;

/// The only file that knows about Supabase Auth.
class AuthRepository {
  AuthRepository(this._client, this._codes);

  final GoTrueClient _client;

  /// Signs in with a code from an email. It stores nothing, so the phone is not
  /// signed in until there is a password that only its owner knows.
  final GoTrueClient _codes;

  /// The last code that worked. It works only once, but what comes after it can
  /// fail and be tried again.
  (String, String)? _entered;

  bool get signedIn => _client.currentSession != null;

  /// The name given at sign-up.
  String? get name =>
      _client.currentUser?.userMetadata?['display_name'] as String?;

  /// The session ended, but not by [signOut] on this phone.
  late final Stream<void> sessionEnded = _client.onAuthStateChange
      // Failed token refreshes. The client tries them again.
      .handleError((_) {})
      .where(
        (state) =>
            state.event == AuthChangeEvent.signedOut &&
            state.signOutReason != SignOutReason.userInitiated,
      );

  Future<void> signIn(String email, String password) => _guard(
    () => _client.signInWithPassword(email: email, password: password),
  );

  /// Emails a 6-digit code, see [verifyCode].
  Future<void> signUp(String name, String email, String password) => _guard(
    () async {
      final result = await _client.signUp(
        email: email,
        password: password,
        data: {'display_name': name},
      );
      // Supabase answers a taken email with a made-up user without identities.
      if (result.user?.identities?.isEmpty ?? false) {
        throw AuthFailure.emailTaken;
      }
    },
  );

  /// Confirms the email and signs in. Saves the [password] and [name] again:
  /// Supabase keeps those of the first sign-up with this [email], and that can
  /// have been somebody else.
  Future<void> verifyCode(
    String email,
    String code, {
    required String password,
    String? name,
  }) => _guard(() async {
    await _enter(email, code, OtpType.signup);
    final data = name == null ? null : {'display_name': name};
    try {
      await _codes.updateUser(UserAttributes(password: password, data: data));
    } on AuthException catch (e) {
      if (e.code != 'same_password') rethrow;
      if (data != null) await _codes.updateUser(UserAttributes(data: data));
    }
    await _client.signInWithPassword(email: email, password: password);
    await forgetCode();
  });

  Future<void> _enter(String email, String code, OtpType type) async {
    if (_entered == (email, code)) return;
    await _codes.verifyOTP(email: email, token: code, type: type);
    _entered = (email, code);
  }

  /// Ends what a code from an email allowed.
  Future<void> forgetCode() async {
    _entered = null;
    try {
      await _codes.signOut();
    } on AuthException catch (_) {}
  }

  Future<void> resendCode(String email) =>
      _guard(() => _client.resend(email: email, type: OtpType.signup));

  /// Emails a 6-digit code, see [verifyResetCode]. Not resetPasswordForEmail:
  /// that one never says when nobody has this [email].
  Future<void> sendResetCode(String email) => _guard(
    () => _client.signInWithOtp(email: email, shouldCreateUser: false),
  );

  /// Allows [updatePassword], until [forgetCode]. The phone is not signed in.
  Future<void> verifyResetCode(String email, String code) =>
      _guard(() => _enter(email, code, OtpType.email));

  /// Needs [verifyResetCode]. Supabase signs out all devices.
  Future<void> updatePassword(String password) async {
    await _guard(() => _codes.updateUser(UserAttributes(password: password)));
    await forgetCode();
  }

  /// The session on this phone is gone even when the server cannot be reached.
  Future<void> signOut() async {
    try {
      await _client.signOut();
    } on AuthException catch (_) {}
  }

  static Future<void> _guard(Future<void> Function() call) async {
    try {
      await call();
    } on AuthException catch (e) {
      throw AuthFailure.from(e);
    }
  }
}

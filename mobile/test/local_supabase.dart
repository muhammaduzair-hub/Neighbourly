import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// For tests against a local Supabase:
///
///     supabase start
///     flutter test test/<name>_local_test.dart --dart-define-from-file=env/dev.json
///
/// They are skipped without the define, and never run against a hosted project.
const localUrl = String.fromEnvironment('SUPABASE_URL');
const localKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const _mail = 'http://127.0.0.1:54324/api/v1';

final Object skipUnlessLocal = Uri.tryParse(localUrl)?.host == '127.0.0.1'
    ? false
    : 'Needs a local Supabase, see local_supabase.dart';

class MemoryStorage extends GotrueAsyncStorage {
  final _items = <String, String>{};
  @override
  Future<String?> getItem({required String key}) async => _items[key];
  @override
  Future<void> removeItem({required String key}) async => _items.remove(key);
  @override
  Future<void> setItem({required String key, required String value}) async =>
      _items[key] = value;
}

String newEmail() =>
    'test-${DateTime.now().microsecondsSinceEpoch}@example.com';

Future<Map<String, dynamic>> _get(String url) async {
  final request = await HttpClient().getUrl(Uri.parse(url));
  final response = await request.close();
  return jsonDecode(await utf8.decodeStream(response)) as Map<String, dynamic>;
}

/// Text of the newest email to [to] with [subject].
Future<String> emailTo(String to, String subject) async {
  for (var i = 0; i < 20; i++) {
    final list = await _get(
      '$_mail/search?query=${Uri.encodeQueryComponent('to:$to')}',
    );
    for (final m in list['messages'] as List) {
      if ((m as Map)['Subject'] == subject) {
        return (await _get('$_mail/message/${m['ID']}'))['HTML'] as String;
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  fail('No email "$subject" to $to');
}

Future<String> codeFor(
  String email, {
  String subject = 'Your Neighbourly code',
  String? after,
}) async {
  for (var i = 0; i < 20; i++) {
    final code = RegExp(r'>(\d{6})<')
        .firstMatch(await emailTo(email, subject))!
        .group(1)!;
    if (code != after) return code;
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  fail('No new code to $email');
}

GoTrueClient testAuthClient([String url = '$localUrl/auth/v1']) => GoTrueClient(
  url: url,
  headers: {'apikey': localKey},
  asyncStorage: MemoryStorage(),
  autoRefreshToken: false,
  flowType: AuthFlowType.implicit,
);

/// A phone, like initBackend makes it.
AuthRepository testAuth([GoTrueClient? client]) =>
    AuthRepository(client ?? testAuthClient(), testAuthClient());

SupabaseClient testClient(String url) => SupabaseClient(
  url,
  localKey,
  authOptions: AuthClientOptions(
    autoRefreshToken: false,
    pkceAsyncStorage: MemoryStorage(),
  ),
);

/// Signs a new person up and in.
Future<SupabaseClient> join(String name) async {
  final db = testClient(localUrl);
  final email = newEmail();
  await db.auth.signUp(
    email: email,
    password: 'Maple2026x',
    data: {'display_name': name},
  );
  await db.auth.verifyOTP(
    email: email,
    token: await codeFor(email),
    type: OtpType.signup,
  );
  return db;
}

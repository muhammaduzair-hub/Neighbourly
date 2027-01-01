import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

/// A random (version 4) UUID.
String newId() {
  final random = Random.secure();
  final b = [for (var i = 0; i < 16; i++) random.nextInt(256)];
  b[6] = b[6] & 0x0f | 0x40;
  b[8] = b[8] & 0x3f | 0x80;
  final hex = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// The id to publish something with. Trying the same content again gives the
/// same id, because an answer can get lost after the server saved it.
class RetryId {
  String? _content;
  String _id = '';

  String of(String content) {
    if (content != _content) {
      _content = content;
      _id = newId();
    }
    return _id;
  }

  /// It got through. The same content is something new from now on.
  void done() => _content = null;
}

extension InsertOnce on SupabaseClient {
  /// Adds [row] and returns its [columns], also when it got through before.
  Future<Map<String, dynamic>> insertOnce(
    String table,
    Map<String, Object?> row, {
    String columns = 'id',
  }) async {
    try {
      return await from(table).insert(row).select(columns).single();
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow; // unique_violation
      return from(table).select(columns).eq('id', row['id']!).single();
    }
  }
}

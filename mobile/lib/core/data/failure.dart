import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Why a data call failed, in terms the screens can explain.
enum Failure implements Exception {
  offline,

  /// Wrote to or requested services from too many people today.
  tooManyChats,

  /// Changed the own area too often today.
  tooManyMoves,

  /// The step is not possible (any more), so what is on screen is old.
  changed,

  /// The account still has orders that others count on.
  openOrders,

  /// The account is suspended: it can look, but add nothing.
  suspended,
  other,
}

/// Runs a Supabase call and turns its errors into a [Failure].
Future<T> guard<T>(
  Future<T> Function() call, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  try {
    return await call().timeout(timeout);
  } on SocketException {
    throw Failure.offline;
  } on TimeoutException {
    throw Failure.offline;
  } on AuthRetryableFetchException {
    throw Failure.offline;
  } on PostgrestException catch (e) {
    debugPrint('Data call failed: $e');
    throw switch (e.code) {
      'PT429' => Failure.tooManyChats,
      'NB429' => Failure.tooManyMoves,
      '55000' => Failure.changed,
      'PT409' => Failure.openOrders,
      'NB403' => Failure.suspended,
      _ => Failure.other,
    };
  } on Exception catch (e) {
    debugPrint('Data call failed: $e');
    throw Failure.other;
  } on TypeError catch (e) {
    // An answer that does not look as expected.
    debugPrint('Data call failed: $e');
    throw Failure.other;
  }
}

/// Loads again after a change that got through. When only this fails, the change
/// still counts, and the screen shows it later.
Future<void> reload(Future<void> Function() load) async {
  try {
    await load();
  } on Failure catch (f) {
    debugPrint('Reload after a change failed: $f');
  }
}

extension SignedInId on SupabaseClient {
  /// The signed-in person. A call can outlive its session, so this can fail.
  String get me => auth.currentUser?.id ?? (throw Failure.other);
}

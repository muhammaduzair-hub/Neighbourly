import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

const _insert = PostgresChangeEvent.insert;
const _update = PostgresChangeEvent.update;

extension LiveChanges on SupabaseClient {
  /// Fires when a row I may see was added to one of [inserts] or changed in one
  /// of [updates], and each time the connection is ready again, because changes
  /// in between were missed.
  Stream<void> live(
    String name, {
    List<String> inserts = const [],
    List<String> updates = const [],
  }) {
    RealtimeChannel? open;
    late final StreamController<void> out;
    void changed(Object? _) {
      if (!out.isClosed) out.add(null);
    }

    out = StreamController(
      onListen: () {
        final it = open = channel(name);
        for (final (event, table) in [
          for (final t in inserts) (_insert, t),
          for (final t in updates) (_update, t),
        ]) {
          it.onPostgresChanges(
            event: event,
            schema: 'public',
            table: table,
            callback: changed,
          );
        }
        it.onSystemEvents(changed).subscribe();
      },
      onCancel: () async {
        await removeChannel(open!);
      },
    );
    return out.stream;
  }
}

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/failure.dart';
import '../../../core/data/live.dart';

/// Something that happened to a post, help request, event or order of mine, or
/// to one I take part in.
class Activity {
  const Activity({
    required this.id,
    required this.kind,
    required this.type,
    required this.itemId,
    required this.title,
    required this.at,
    this.who,
    this.mine = false,
    this.read = false,
  });

  final String id;

  /// comment, offer, chosen, thanked, joined, place, changed or cancelled. For
  /// orders the new status, or replied.
  final String kind;

  /// post, help, event or order, with its id and title.
  final String type;
  final String itemId;
  final String title;

  /// Who did it. Null when it is about the event itself.
  final String? who;

  /// Whether the item is mine. For orders: whether I am the provider.
  final bool mine;
  final bool read;
  final DateTime at;

  Activity asRead() => Activity(
    id: id,
    kind: kind,
    type: type,
    itemId: itemId,
    title: title,
    at: at,
    who: who,
    mine: mine,
    read: true,
  );
}

/// Set by initBackend. Tests put a fake here.
late ActivityRepository activityData;

/// The activity list. The database writes it.
class ActivityRepository {
  ActivityRepository(this._db);

  final SupabaseClient _db;

  /// Newest first.
  // ponytail: the newest 50; page them like posts when people look further back.
  Future<List<Activity>> list() => guard(() async {
    final rows = await _db
        .from('my_activity')
        .select()
        .order('created_at')
        .limit(50);
    return [
      for (final r in rows)
        Activity(
          id: r['id'] as String,
          kind: r['kind'] as String,
          type: r['item_type'] as String,
          itemId: r['item_id'] as String,
          title: r['title'] as String,
          who: r['actor_name'] as String?,
          mine: r['mine'] as bool,
          read: r['read'] as bool,
          at: DateTime.parse(r['created_at'] as String),
        ),
    ];
  });

  /// Marks what happened until [upTo] as read, all of it or only [id]. What
  /// came later was not on the screen yet and stays unread.
  Future<void> markRead(DateTime upTo, {String? id}) => guard(() async {
    final query = _db
        .from('notifications')
        .update({'read': true})
        .eq('read', false)
        .lte('created_at', upTo.toUtc().toIso8601String());
    await (id == null ? query : query.eq('id', id));
  });

  /// Fires when [list] changed.
  Stream<void> changes() => _db.live(
    'my-activity',
    inserts: ['notifications'],
    updates: ['notifications'],
  );
}

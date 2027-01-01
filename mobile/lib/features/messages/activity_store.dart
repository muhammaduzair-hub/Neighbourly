import '../../core/state/live_list.dart';
import 'data/activity_repository.dart';

final activityStore = ActivityStore();

/// What happened to my posts, requests and events, newest first.
class ActivityStore extends LiveList<Activity> {
  @override
  Future<List<Activity>> fetch() => activityData.list();

  @override
  Stream<void> changes() => activityData.changes();

  int get unread => items.where((a) => !a.read).length;

  /// Marks one, or everything on the list, as read. Shows at once; the list
  /// from the server then tells what became of it.
  Future<void> markRead([Activity? one]) async {
    if (one?.read ?? unread == 0) return;
    final upTo = (one ?? items.first).at;
    replace([
      for (final a in items) one == null || a.id == one.id ? a.asRead() : a,
    ]);
    try {
      await activityData.markRead(upTo, id: one?.id);
    } finally {
      await load();
    }
  }
}

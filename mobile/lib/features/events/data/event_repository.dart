import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/failure.dart';
import '../../../core/data/once.dart';
import '../../feed/data/feed_repository.dart' show PostComment;

class NearbyEvent {
  const NearbyEvent({
    required this.id,
    required this.hostId,
    required this.host,
    required this.title,
    required this.text,
    required this.area,
    required this.at,
    required this.limit,
    this.address,
    this.cover,
    this.going = 1,
    this.place = 0,
    this.km = 0,
    this.cancelled = false,
    this.mine = false,
  });

  final String id;
  final String hostId;
  final String host;
  final String title;
  final String text;

  /// Where it is, for everyone, and the exact address for people going.
  final String area;
  final String? address;

  /// Path of the cover photo.
  final String? cover;
  final DateTime at;
  final int limit;
  final int going;

  /// My place in the order of joining; 0 when I did not join.
  final int place;
  final double km;
  final bool cancelled;
  final bool mine;

  bool get joined => place > 0 && place <= limit;
  bool get waiting => place > limit;
  bool get full => going >= limit;
  bool get started => at.isBefore(DateTime.now());

  /// Off the lists; it can still be opened from the activity list.
  bool get over => at.isBefore(DateTime.now().subtract(_stays));
  static const _stays = Duration(hours: 3);
}

class EventPerson {
  const EventPerson(this.name, [this.avatar]);

  final String name;
  final String? avatar;
}

/// Set by initBackend. Tests put a fake here.
late EventRepository eventData;

/// Events, who is going and the discussion. The database decides what is near,
/// who has a place and who gets the address.
class EventRepository {
  EventRepository(this._db);

  final SupabaseClient _db;

  /// Soonest first. An event stays for three hours after it starts.
  // ponytail: the next 100; page them like posts when an area has more.
  Future<List<NearbyEvent>> nearby() => guard(() async {
    final me = _db.me;
    final from = DateTime.now().toUtc().subtract(NearbyEvent._stays);
    final rows = await _db
        .from('nearby_events')
        .select()
        .gte('starts_at', from.toIso8601String())
        .order('starts_at', ascending: true)
        .limit(100);
    return [for (final r in rows) _read(r, me)];
  });

  /// Null when it is no longer visible to me.
  Future<NearbyEvent?> one(String id) => guard(() async {
    final r = await _db
        .from('nearby_events')
        .select()
        .eq('id', id)
        .maybeSingle();
    return r == null ? null : _read(r, _db.me);
  });

  static NearbyEvent _read(Map<String, dynamic> r, String me) => NearbyEvent(
    id: r['id'] as String,
    hostId: r['author_id'] as String,
    host: r['author_name'] as String,
    title: r['title'] as String,
    text: r['body'] as String,
    area: r['area'] as String,
    address: r['address'] as String?,
    cover: r['cover_path'] as String?,
    at: DateTime.parse(r['starts_at'] as String).toLocal(),
    limit: r['place_limit'] as int,
    going: r['going_count'] as int,
    place: r['my_place'] as int,
    km: (r['distance_km'] as num).toDouble(),
    cancelled: r['status'] == 'cancelled',
    mine: r['author_id'] == me,
  );

  static Map<String, Object?> _details(
    String title,
    String area,
    String address,
    DateTime at,
    int limit,
  ) => {
    'title': title,
    'area': area,
    'address': address.isEmpty ? null : address,
    'starts_at': at.toUtc().toIso8601String(),
    'place_limit': limit,
  };

  /// Returns the id of the new event. The host is going from the start. Creating
  /// it again with the same [key] adds nothing, see [RetryId].
  Future<String> create({
    required String title,
    required String text,
    required String area,
    required String address,
    required DateTime at,
    required int limit,
    String? cover,
    String? key,
  }) => guard(() async {
    final r = await _db.insertOnce('events', {
      'id': key ?? newId(),
      ..._details(title, area, address, at, limit),
      'body': text,
      'cover_path': cover,
    });
    return r['id'] as String;
  });

  Future<void> edit(
    String id, {
    required String title,
    required String area,
    required String address,
    required DateTime at,
    required int limit,
  }) => _update(id, _details(title, area, address, at, limit));

  Future<void> cancel(String id) => _update(id, {'status': 'cancelled'});

  Future<void> _update(String id, Map<String, Object?> values) =>
      guard(() => _db.from('events').update(values).eq('id', id));

  /// Takes a place, or the next one on the waitlist when it is full.
  Future<void> join(String id) => guard(
    () => _db.from('event_participants').upsert({
      'event_id': id,
    }, ignoreDuplicates: true),
  );

  Future<void> leave(String id) => guard(
    () => _db
        .from('event_participants')
        .delete()
        .eq('event_id', id)
        .eq('user_id', _db.me),
  );

  /// People going who let me see it, in the order they joined.
  Future<List<EventPerson>> people(String id) => guard(() async {
    final rows = await _db
        .from('event_people')
        .select('name, avatar')
        .eq('event_id', id)
        .order('place', ascending: true);
    return [
      for (final r in rows)
        EventPerson(r['name'] as String, r['avatar'] as String?),
    ];
  });

  Future<List<PostComment>> comments(String id) => guard(() async {
    final me = _db.me;
    final rows = await _db
        .from('event_discussion')
        .select('id, author_id, author_name, body')
        .eq('event_id', id)
        .order('created_at', ascending: true)
        .limit(200);
    return [
      for (final r in rows)
        PostComment(
          id: r['id'] as String,
          who: r['author_name'] as String,
          text: r['body'] as String,
          mine: r['author_id'] == me,
        ),
    ];
  });

  Future<PostComment> addComment(
    String id,
    String who,
    String text, [
    String? key,
  ]) => guard(() async {
    final r = await _db.insertOnce('event_comments', {
      'id': key ?? newId(),
      'event_id': id,
      'body': text,
    });
    return PostComment(id: r['id'] as String, who: who, text: text, mine: true);
  });

  Future<void> deleteComment(String commentId) => guard(
    () => _db
        .from('event_comments')
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', commentId),
  );
}

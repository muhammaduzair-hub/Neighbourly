import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/failure.dart';
import '../../../core/data/once.dart';

/// Stored as these fixed ids; the database accepts no others.
const helpCategories = [
  'Tools & DIY',
  'Moving help',
  'Plants & pets',
  'Recommendations',
  'Household help',
];

class HelpRequest {
  const HelpRequest({
    required this.id,
    required this.authorId,
    required this.who,
    required this.since,
    required this.title,
    required this.category,
    required this.text,
    required this.at,
    this.avatar,
    this.media = const [],
    this.preferred,
    this.address,
    this.helperId,
    this.km = 0,
    this.responses = 0,
    this.resolved = false,
    this.thanked = false,
    this.offered = false,
    this.chosenMe = false,
    this.mine = false,
  });

  final String id;
  final String authorId;
  final String who;
  final String? avatar;

  /// The year the author joined.
  final int since;
  final String title;
  final String category;
  final String text;
  final DateTime at;

  /// Paths of the photos.
  final List<String> media;
  final DateTime? preferred;

  /// Only there for the author and the chosen helper, until it is resolved.
  final String? address;

  /// The chosen helper.
  final String? helperId;
  final double km;
  final int responses;
  final bool resolved;
  final bool thanked;

  /// Whether I offered to help, and whether I was chosen.
  final bool offered;
  final bool chosenMe;
  final bool mine;
}

class HelpOffer {
  const HelpOffer({
    required this.helperId,
    required this.who,
    required this.text,
    this.avatar,
  });

  final String helperId;
  final String who;
  final String? avatar;
  final String text;
}

/// Set by initBackend. Tests put a fake here.
late HelpRepository helpData;

/// Help requests and offers. The database decides what is near, who can be
/// chosen and who gets the address.
class HelpRepository {
  HelpRepository(this._db);

  final SupabaseClient _db;

  /// Open requests nearby, newest first, and resolved ones I am part of.
  // ponytail: the newest 100; page them like posts when an area has more.
  Future<List<HelpRequest>> nearby() => guard(() async {
    final me = _db.me;
    final rows = await _db
        .from('nearby_help')
        .select()
        .or('status.eq.open,author_id.eq.$me,helper_id.eq.$me')
        .order('created_at')
        .limit(100);
    return [for (final r in rows) _read(r, me)];
  });

  /// Null when it was deleted or is no longer visible to me.
  Future<HelpRequest?> one(String id) => guard(() async {
    final r = await _db.from('nearby_help').select().eq('id', id).maybeSingle();
    return r == null ? null : _read(r, _db.me);
  });

  static HelpRequest _read(Map<String, dynamic> r, String me) => HelpRequest(
    id: r['id'] as String,
    authorId: r['author_id'] as String,
    who: r['author_name'] as String,
    avatar: r['author_avatar'] as String?,
    since: DateTime.parse(r['author_since'] as String).year,
    title: r['title'] as String,
    category: r['category'] as String,
    text: r['body'] as String,
    media: List.from(r['media_paths'] as List),
    at: DateTime.parse(r['created_at'] as String),
    preferred: DateTime.tryParse(r['preferred_at'] as String? ?? '')?.toLocal(),
    address: r['address'] as String?,
    helperId: r['helper_id'] as String?,
    km: (r['distance_km'] as num).toDouble(),
    responses: r['response_count'] as int,
    resolved: r['status'] == 'resolved',
    thanked: r['thanked'] as bool,
    offered: r['offered'] as bool,
    chosenMe: r['helper_id'] == me,
    mine: r['author_id'] == me,
  );

  /// Returns the id of the new request. Asking again with the same [key] adds
  /// nothing, see [RetryId].
  Future<String> ask({
    required String title,
    required String category,
    required String text,
    DateTime? preferred,
    List<String> media = const [],
    String? key,
  }) => guard(() async {
    final r = await _db.insertOnce('help_requests', {
      'id': key ?? newId(),
      'title': title,
      'category': category,
      'body': text,
      'preferred_at': preferred?.toUtc().toIso8601String(),
      'media_paths': media,
    });
    return r['id'] as String;
  });

  /// Oldest first.
  Future<List<HelpOffer>> offers(String id) => guard(() async {
    final rows = await _db
        .from('help_offers')
        .select()
        .eq('request_id', id)
        .order('created_at', ascending: true)
        .limit(200);
    return [
      for (final r in rows)
        HelpOffer(
          helperId: r['helper_id'] as String,
          who: r['helper_name'] as String,
          avatar: r['helper_avatar'] as String?,
          text: r['message'] as String,
        ),
    ];
  });

  Future<void> offer(String id, String text) => guard(
    () => _db.from('help_responses').upsert({
      'request_id': id,
      'message': text,
    }, ignoreDuplicates: true),
  );

  /// Takes my offer back.
  Future<void> withdraw(String id) => guard(
    () => _db
        .from('help_responses')
        .delete()
        .eq('request_id', id)
        .eq('helper_id', _db.me),
  );

  Future<void> choose(String id, String helperId, String? address) =>
      _update(id, {'helper_id': helperId, 'address': address});

  Future<void> resolve(String id) => _update(id, {'status': 'resolved'});

  Future<void> thank(String id) => _update(id, {'thanked': true});

  Future<void> delete(String id) =>
      _update(id, {'deleted_at': DateTime.now().toUtc().toIso8601String()});

  Future<void> _update(String id, Map<String, Object?> values) =>
      guard(() => _db.from('help_requests').update(values).eq('id', id));
}

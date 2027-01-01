import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/area.dart';
import '../../../core/data/failure.dart';

/// What the activity list can have news about.
const newsKinds = ['post', 'help', 'event', 'order'];

class Profile {
  const Profile({
    required this.name,
    required this.shownName,
    this.bio = '',
    this.city = '',
    this.hood = '',
    this.avatar,
    this.radiusKm = 5,
    this.hasArea = false,
    this.settings = const {},
    this.workDays = const {},
    required this.memberSince,
  });

  final String name;

  /// The name neighbours see: "Amina K." unless I show the full one.
  final String shownName;
  final String bio;
  final String city;
  final String hood;
  final String? avatar;
  final int radiusKm;
  final bool hasArea;

  /// The saved switches, see [ProfileRepository.saveSettings].
  final Map<String, bool> settings;

  /// Days I take bookings as a provider, 1 is Monday.
  final Set<int> workDays;
  final int memberSince;
}

/// Set by initBackend. Tests put a fake here.
late ProfileRepository profiles;

/// The signed-in person's own profile and block list.
class ProfileRepository {
  ProfileRepository(this._db);

  final SupabaseClient _db;

  Future<Profile> load() => guard(() async {
    final [shown, private] = await Future.wait<dynamic>([
      _db
          .from('user_profiles')
          .select(
            'display_name, bio, city, neighbourhood, avatar_path, created_at, '
            'work_days',
          )
          .eq('user_id', _db.me)
          .single(),
      _db.rpc<dynamic>('my_profile_private').single(),
    ]);
    final privacy = private['privacy_settings'] as Map;
    final contact = private['contact_preferences'] as Map;
    final news = private['notification_settings'] as Map;
    return Profile(
      name: private['full_name'] as String,
      shownName: shown['display_name'] as String,
      bio: shown['bio'] as String? ?? '',
      city: shown['city'] as String? ?? '',
      hood: shown['neighbourhood'] as String? ?? '',
      avatar: shown['avatar_path'] as String?,
      radiusKm: (private['discovery_radius_km'] as num).round(),
      hasArea: private['loc_lat'] != null,
      settings: {
        'showEvents': privacy['show_events_rsvp'] != false,
        'fullName': privacy['show_full_name'] == true,
        'showRating': privacy['show_rating'] != false,
        'contactPhone': contact['phone'] == true,
        'contactEmail': contact['email'] == true,
        for (final kind in newsKinds) 'news.$kind': news[kind] != false,
      },
      workDays: Set.from(shown['work_days'] as List),
      memberSince: DateTime.parse(shown['created_at'] as String).year,
    );
  });

  /// Returns the name neighbours see from now on.
  Future<String> _update(Map<String, Object?> values) => guard(() async {
    final r = await _db
        .from('user_profiles')
        .update(values)
        .eq('user_id', _db.me)
        .select('display_name')
        .single();
    return r['display_name'] as String;
  });

  /// Returns the name neighbours see from now on.
  Future<String> save({
    required String name,
    required String bio,
    required String city,
    required String hood,
  }) => _update({
    'full_name': name,
    'bio': bio,
    'city': city,
    'neighbourhood': hood,
  });

  Future<void> saveAvatar(String? path) => _update({'avatar_path': path});

  Future<void> saveWorkDays(Set<int> days) =>
      _update({'work_days': days.toList()..sort()});

  Future<void> saveRadius(int km) => _update({'discovery_radius_km': km});

  /// Saves all the switches of [Profile.settings]. Returns the name neighbours
  /// see from now on.
  // ponytail: phone and email are only kept; nothing shows them yet.
  Future<String> saveSettings(Map<String, bool> on) => _update({
    'privacy_settings': {
      'show_events_rsvp': on['showEvents'],
      'show_full_name': on['fullName'],
      'show_rating': on['showRating'],
    },
    'contact_preferences': {
      'in_app': true,
      'phone': on['contactPhone'],
      'email': on['contactEmail'],
    },
    'notification_settings': {
      for (final kind in newsKinds) kind: on['news.$kind'],
    },
  });

  /// Everything I wrote or set. `photos` lists all files in my folder.
  Future<Map<String, dynamic>> export() => guard(
    () => _db.rpc<Map<String, dynamic>>('export_my_data'),
    timeout: const Duration(seconds: 60),
  );

  /// Deletes the account and everything it shared. The photos have to be gone
  /// already. Harmless when the account is gone too.
  Future<void> deleteAccount() =>
      guard(() => _db.rpc<void>('delete_my_account'));

  Future<void> saveArea(Area area) =>
      _update({'loc_lat': area.lat, 'loc_lng': area.lng});

  /// Blocked people: id to name.
  Future<Map<String, String>> blocked() => _hidden('block');

  Future<Map<String, String>> _hidden(String kind) => guard(() async {
    final rows = await _db
        .from('my_hidden_people')
        .select('person_id, name')
        .eq('kind', kind)
        .or(
          'until.is.null,until.gt.${DateTime.now().toUtc().toIso8601String()}',
        )
        .order('created_at');
    return {
      for (final r in rows) r['person_id'] as String: r['name'] as String,
    };
  });

  Future<void> block(String id) => guard(
    () => _db.from('user_blocks').upsert({
      'blocked_id': id,
    }, ignoreDuplicates: true),
  );

  /// Muted people: id to name.
  Future<Map<String, String>> muted() => _hidden('mute');

  /// Until it is taken back when [hours] is null.
  Future<void> mute(String id, {int? hours}) => guard(
    () => _db.from('user_mutes').upsert({
      'muted_id': id,
      'until': hours == null
          ? null
          : DateTime.now()
                .toUtc()
                .add(Duration(hours: hours))
                .toIso8601String(),
    }, onConflict: 'muter_id,muted_id'),
  );

  Future<void> unmute(String id) =>
      guard(() => _db.from('user_mutes').delete().eq('muted_id', id));

  Future<void> unblock(String id) => guard(
    () => _db
        .from('user_blocks')
        .delete()
        .eq('blocker_id', _db.me)
        .eq('blocked_id', id),
  );
}

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/failure.dart';
import '../../../core/data/once.dart';

/// Stored as these fixed ids; the database accepts no others.
const serviceCategories = [
  'Electrician',
  'Plumber',
  'Home tutor',
  'Mechanic',
  'Home chef',
  'Cleaning',
  'Beautician',
  'Freelancer / design',
];

class Service {
  const Service({
    required this.id,
    required this.providerId,
    required this.who,
    required this.title,
    required this.category,
    required this.text,
    required this.radiusKm,
    this.price,
    this.avatar,
    this.area = '',
    this.media = const [],
    this.workDays = const {1, 2, 3, 4, 5, 6, 7},
    this.active = true,
    this.km = 0,
    this.rating,
    this.reviews = 0,
    this.requests = 0,
    this.mine = false,
  });

  final String id;
  final String providerId;
  final String who;
  final String? avatar;

  /// The neighbourhood of the provider, as they wrote it.
  final String area;
  final String title;
  final String category;
  final String text;

  /// Whole rupees. Null when each job gets its own quote.
  final int? price;

  /// How far from them the provider goes.
  final int radiusKm;

  /// Paths of the photos.
  final List<String> media;

  /// Days they take bookings, 1 is Monday.
  final Set<int> workDays;

  /// Whether others can see it.
  final bool active;
  final double km;

  /// Of the provider, over all their services. Null without reviews.
  final double? rating;
  final int reviews;

  /// How often it was requested. Only known for my own.
  final int requests;
  final bool mine;
}

class ServiceReview {
  const ServiceReview({
    required this.orderId,
    required this.who,
    required this.stars,
    required this.text,
    this.reply,
  });

  final String orderId;
  final String who;
  final int stars;
  final String text;
  final String? reply;
}

/// Set by initBackend. Tests put a fake here.
late ServiceRepository serviceData;

/// Services neighbours offer. The database decides who can see which.
class ServiceRepository {
  ServiceRepository(this._db);

  final SupabaseClient _db;

  /// Nearby and my own, newest first.
  // ponytail: the newest 100; page them like posts when an area has more.
  Future<List<Service>> nearby() => guard(() async {
    final me = _db.me;
    final rows = await _db
        .from('nearby_services')
        .select()
        .order('created_at')
        .limit(100);
    return [
      for (final r in rows)
        Service(
          id: r['id'] as String,
          providerId: r['provider_id'] as String,
          who: r['provider_name'] as String,
          avatar: r['provider_avatar'] as String?,
          area: r['area'] as String? ?? '',
          title: r['title'] as String,
          category: r['category'] as String,
          text: r['body'] as String,
          price: r['price'] as int?,
          radiusKm: r['radius_km'] as int,
          media: List.from(r['media_paths'] as List),
          workDays: Set.from(r['work_days'] as List),
          active: r['active'] as bool,
          km: (r['distance_km'] as num).toDouble(),
          rating: (r['rating'] as num?)?.toDouble(),
          reviews: r['reviews'] as int,
          requests: r['requests'] as int? ?? 0,
          mine: r['provider_id'] == me,
        ),
    ];
  });

  /// Of all services of one provider, newest first.
  Future<List<ServiceReview>> reviews(String providerId) => guard(() async {
    final rows = await _db
        .from('provider_reviews')
        .select()
        .eq('provider_id', providerId)
        .order('created_at')
        .limit(100);
    return [
      for (final r in rows)
        ServiceReview(
          orderId: r['order_id'] as String,
          who: r['customer_name'] as String,
          stars: r['stars'] as int,
          text: r['body'] as String,
          reply: r['reply'] as String?,
        ),
    ];
  });

  /// Adds a service, or changes the one with this [id]. The photos stay as
  /// they were first. Adding it again with the same [key] adds nothing, see
  /// [RetryId].
  Future<void> save({
    String? id,
    required String title,
    required String category,
    required String text,
    required int? price,
    required int radiusKm,
    List<String> media = const [],
    bool active = true,
    String? key,
  }) => guard(() async {
    final values = {
      'title': title,
      'category': category,
      'body': text,
      'price': price,
      'radius_km': radiusKm,
    };
    id == null
        ? await _db.insertOnce('service_listings', {
            'id': key ?? newId(),
            ...values,
            'media_paths': media,
            'active': active,
          })
        : await _db.from('service_listings').update(values).eq('id', id);
  });

  Future<void> setActive(String id, {required bool on}) => guard(
    () => _db.from('service_listings').update({'active': on}).eq('id', id),
  );

  Future<void> delete(String id) => guard(
    () => _db
        .from('service_listings')
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id),
  );
}

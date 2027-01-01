import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/failure.dart';
import '../../../core/data/live.dart';

enum OrderStatus {
  requested('requested'),
  quoted('quoted'),
  accepted('accepted'),
  scheduled('scheduled'),
  inProgress('in_progress'),
  completed('completed'),
  reviewed('reviewed'),
  declined('declined'),
  cancelled('cancelled');

  const OrderStatus(this.id);

  /// What the database calls it.
  final String id;

  static OrderStatus of(String id) => values.firstWhere((s) => s.id == id);

  /// Declined or cancelled.
  bool get ended => this == declined || this == cancelled;

  /// Whether something is left to do before the work is done.
  bool get open => index < completed.index;

  /// Whether both sides count on it.
  bool get agreed => open && index >= accepted.index;
}

/// What a side can do with an order. The names are the ones the database knows.
enum OrderAction { quote, accept, decline, cancel, schedule, start, complete }

class OrderStep {
  const OrderStep(this.status, this.at, {this.mine = false});

  final OrderStatus status;
  final DateTime at;

  /// Whether I did it.
  final bool mine;
}

class ServiceOrder {
  const ServiceOrder({
    required this.id,
    required this.title,
    required this.day,
    required this.part,
    required this.status,
    required this.otherId,
    required this.other,
    required this.steps,
    this.listingId,
    this.note,
    this.amount,
    this.included,
    this.quotes = 0,
    this.quoteUntil,
    this.scheduledAt,
    this.reason,
    this.selling = false,
    this.otherAvatar,
    this.otherArea = '',
    this.stars,
    this.review,
    this.reply,
    this.workDays = const {1, 2, 3, 4, 5, 6, 7},
  });

  final String id;

  /// Null when the service was removed for good.
  final String? listingId;
  final String title;
  final String? note;

  /// When the customer would like it: a day, and morning, afternoon or evening.
  final DateTime day;
  final String part;
  final OrderStatus status;

  /// Whole rupees: the fixed price, or the quote.
  final int? amount;

  /// What the quote covers.
  final String? included;

  /// How many quotes were sent; the second is the last.
  final int quotes;
  final DateTime? quoteUntil;
  final DateTime? scheduledAt;

  /// Why it was declined or cancelled.
  final String? reason;

  /// Whether I am the provider.
  final bool selling;

  /// The other side.
  final String otherId;
  final String other;
  final String? otherAvatar;
  final String otherArea;
  final int? stars;
  final String? review;
  final String? reply;

  /// Days the provider works, 1 is Monday. Only right for the customer.
  final Set<int> workDays;

  /// Everything that happened, oldest first.
  final List<OrderStep> steps;

  bool get quoteOver =>
      status == OrderStatus.quoted &&
      !(quoteUntil?.isAfter(DateTime.now()) ?? true);

  /// Whether the booked time has come.
  bool get due => !(scheduledAt?.isAfter(DateTime.now()) ?? true);

  /// Whether the provider can start: from 12 hours ahead, as the database has it.
  bool get canStart =>
      !(scheduledAt?.isAfter(DateTime.now().add(const Duration(hours: 12))) ??
          true);
}

/// Set by initBackend. Tests put a fake here.
late OrderRepository orderData;

/// Orders I made or got. The database decides which step is possible; a step
/// that is not (any more) throws [Failure.changed].
class OrderRepository {
  OrderRepository(this._db);

  final SupabaseClient _db;

  /// Newest first.
  // ponytail: the newest 100; page them like posts when providers have more.
  Future<List<ServiceOrder>> mine() => guard(() async {
    final rows = await _db
        .from('my_orders')
        .select()
        .order('created_at')
        .limit(100);
    return [for (final r in rows) _read(r)];
  });

  static DateTime? _time(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toLocal();

  static ServiceOrder _read(Map<String, dynamic> r) => ServiceOrder(
    id: r['id'] as String,
    listingId: r['listing_id'] as String?,
    title: r['title'] as String,
    note: r['note'] as String?,
    day: DateTime.parse(r['preferred_day'] as String),
    part: r['preferred_part'] as String,
    status: OrderStatus.of(r['status'] as String),
    amount: r['amount'] as int?,
    included: r['included'] as String?,
    quotes: r['quotes'] as int,
    quoteUntil: _time(r['quote_until']),
    scheduledAt: _time(r['scheduled_at']),
    reason: r['reason'] as String?,
    selling: r['selling'] as bool,
    otherId: r['other_id'] as String,
    other: r['other_name'] as String,
    otherAvatar: r['other_avatar'] as String?,
    otherArea: r['other_area'] as String? ?? '',
    stars: r['stars'] as int?,
    review: r['review'] as String?,
    reply: r['reply'] as String?,
    workDays: {...?(r['work_days'] as List?)?.cast<int>()},
    steps: [
      for (final s in r['steps'] as List)
        OrderStep(
          OrderStatus.of(s['status'] as String),
          _time(s['at'])!,
          mine: s['mine'] as bool? ?? false,
        ),
    ],
  );

  /// Sending the same [id] again is harmless. [price] is the one on screen; when
  /// it is not right any more, this fails with [Failure.changed].
  Future<void> request(
    String id,
    String listingId, {
    required DateTime day,
    required String part,
    required int? price,
    String? note,
  }) => guard(
    () => _db.rpc<void>(
      'request_service',
      params: {
        'p_id': id,
        'p_listing': listingId,
        'p_day': day.toIso8601String().substring(0, 10),
        'p_part': part,
        'p_price': price,
        'p_note': note,
      },
    ),
  );

  /// [amount] is the quote, or the one that is accepted. [text] says what a
  /// quote includes, or why something is declined. [at] is when to come.
  Future<void> act(
    String id,
    OrderAction action, {
    int? amount,
    String? text,
    DateTime? at,
  }) => guard(
    () => _db.rpc<void>(
      'order_act',
      params: {
        'p_order': id,
        'p_action': action.name,
        'p_amount': amount,
        'p_text': text,
        'p_at': at?.toUtc().toIso8601String(),
        // The day on this phone; the server does not know where it is.
        'p_day': at?.toLocal().toIso8601String().substring(0, 10),
      },
    ),
  );

  Future<void> review(String id, int stars, String text, {bool? again}) =>
      guard(
        () => _db.rpc<void>(
          'review_order',
          params: {
            'p_order': id,
            'p_stars': stars,
            'p_body': text,
            'p_again': again,
          },
        ),
      );

  Future<void> reply(String id, String text) => guard(
    () => _db.rpc<void>(
      'reply_to_review',
      params: {'p_order': id, 'p_text': text},
    ),
  );

  /// Fires when [mine] changed.
  Stream<void> changes() => _db.live(
    'my-orders',
    inserts: ['service_orders'],
    updates: ['service_orders'],
  );
}

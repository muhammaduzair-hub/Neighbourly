import 'package:flutter/widgets.dart';

import '../core/data/area.dart';
import '../core/data/failure.dart';
import '../core/state/app_state.dart';
import '../features/explore/data/service_repository.dart';
import '../features/messages/data/activity_repository.dart';
import '../features/orders/data/order_repository.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  /// The app's text in the current language.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Text for values that are stored as fixed English ids. The ids never change
/// with the language, so data and filters keep working. An unknown id is shown
/// as it is.
extension L10nLabels on AppLocalizations {
  String categoryName(String id) => switch (id) {
    'Tools & DIY' => catTools,
    'Moving help' => catMoving,
    'Plants & pets' => catPlantsPets,
    'Recommendations' => catRecommendations,
    'Household help' => catHousehold,
    'Electrician' => catElectrician,
    'Plumber' => catPlumber,
    'Home tutor' => catTutor,
    'Mechanic' => catMechanic,
    'Home chef' => catChef,
    'Cleaning' => catCleaning,
    'Beautician' => catBeautician,
    'Freelancer / design' => catFreelancer,
    _ => id,
  };

  String priceOption(String id) => switch (id) {
    'Any' => priceAny,
    'Fixed price' => priceFixed,
    'Quote' => priceQuote,
    'Quote on request' => priceOnRequest,
    _ => id,
  };

  String orderStatus(OrderStatus status) => switch (status) {
    OrderStatus.requested => orderRequested,
    OrderStatus.quoted => orderQuoted,
    OrderStatus.accepted => orderAccepted,
    OrderStatus.scheduled => orderScheduled,
    OrderStatus.inProgress => orderInProgress,
    OrderStatus.completed => orderCompleted,
    OrderStatus.reviewed => orderReviewed,
    OrderStatus.declined => orderDeclined,
    OrderStatus.cancelled => orderCancelled,
  };

  /// Post, Help or Event.
  String nearbyKind(NearbyItem x) => x.post != null
      ? postNoun
      : x.help != null
      ? help
      : event;

  /// What happened, in one line.
  String activityText(Activity a) {
    final who = a.who ?? '';
    final title = a.title.replaceAll('\n', ' ');
    if (a.type == 'order') return _orderActivity(a.kind, who, title, a.mine);
    return switch (a.kind) {
      'comment' when a.mine => activityComment(who, title),
      'comment' => activityAnswer(who, title),
      'offer' => activityOffer(who, title),
      'chosen' => activityChosen(who, title),
      'thanked' => activityThanked(who, title),
      'joined' => activityJoined(who, title),
      'place' => activityPlace(title),
      'changed' => activityChanged(title),
      'cancelled' => activityCancelled(title),
      _ => title,
    };
  }

  /// [selling]: whether it is an order I got.
  String _orderActivity(String kind, String who, String title, bool selling) =>
      switch (kind) {
        'requested' => activityOrderRequested(who, title),
        'quoted' => activityOrderQuoted(who, title),
        'accepted' when selling => activityOrderAccepted(who, title),
        'accepted' => activityOrderAcceptedRequest(who, title),
        'declined' when selling => activityOrderDeclined(who, title),
        'declined' => activityOrderDeclinedRequest(who, title),
        'cancelled' => activityOrderCancelled(who, title),
        'scheduled' => activityOrderScheduled(who, title),
        'in_progress' => activityOrderStarted(who, title),
        'completed' => activityOrderCompleted(who, title),
        'reviewed' => activityOrderReviewed(who, title),
        'replied' => activityOrderReplied(who, title),
        _ => title,
      };

  String servicePrice(Service s) =>
      s.price == null ? priceOnRequest : pkr(s.price!);

  /// Null without reviews.
  String? ratingOf(Service s) =>
      s.rating == null ? null : ratingReviews(s.reviews, s.rating!);

  /// `Mon, Tue, Fri`. 1 January 2024 was a Monday.
  String dayNames(Set<int> days) => [
    for (var d = 1; d <= 7; d++)
      if (days.contains(d)) weekday(DateTime(2024, 1, d)),
  ].join(', ');

  String dayPart(String id) => switch (id) {
    'morning' => morning,
    'afternoon' => afternoon,
    _ => evening,
  };

  String failure(Failure f) => switch (f) {
    Failure.offline => couldNotConnect,
    Failure.tooManyChats => tooManyChats,
    Failure.tooManyMoves => tooManyMoves,
    Failure.changed => changedMeanwhile,
    Failure.openOrders => closeOrdersFirst,
    Failure.suspended => accountSuspended,
    Failure.other => somethingWentWrong,
  };

  String areaProblem(AreaProblem p) => switch (p) {
    AreaProblem.off => areaOff,
    AreaProblem.denied => areaDenied,
    AreaProblem.notFound => areaNotFound,
  };

  /// How long ago, or the day after a week.
  String ago(DateTime at) {
    final d = DateTime.now().difference(at);
    if (d.inMinutes < 1) return now;
    if (d.inHours < 1) return minutesAgo(d.inMinutes);
    if (d.inDays < 1) return hoursAgo(d.inHours);
    if (d.inDays < 7) return daysAgo(d.inDays);
    return dayText(at.toLocal());
  }

  /// `7:05 am`.
  String clock(DateTime d) => clockParts(d, d.hour < 12 ? 'am' : 'pm');

  /// Today, Yesterday or the date, between messages.
  String chatDay(DateTime d) => switch (_daysAgo(d)) {
    0 => today,
    1 => yesterday,
    _ => dayText(d),
  };

  /// The time today, then the day.
  String chatTime(DateTime d) => switch (_daysAgo(d)) {
    <= 0 => clock(d),
    1 => yesterday,
    < 7 => weekday(d),
    _ => dayText(d),
  };

  /// In calendar days; UTC so that a clock change cannot shorten one.
  int _daysAgo(DateTime d) {
    final now = DateTime.now();
    return DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  }

  /// `Sat 3 Jan, 7:05 am`.
  String dayTime(DateTime d) => dayTimeParts(d, d.hour < 12 ? 'am' : 'pm');

  /// `Sat 7:05 am`, the way event times are written.
  String eventTime(DateTime d) => eventTimeParts(d, d.hour < 12 ? 'am' : 'pm');
}

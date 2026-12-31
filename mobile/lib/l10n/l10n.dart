import 'package:flutter/widgets.dart';

import '../core/mock/mock_data.dart';
import '../core/state/app_state.dart';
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

  String visibilityOption(String id) => switch (id) {
    'Public' => visibilityPublic,
    'Members only' => visibilityMembers,
    _ => id,
  };

  String priceOption(String id) => switch (id) {
    'Any' => priceAny,
    'Fixed price' => priceFixed,
    'Quote' => priceQuote,
    'Quote on request' => priceOnRequest,
    _ => id,
  };

  String offerStatus(String id) => switch (id) {
    'Offered' => offerOffered,
    'Accepted' => offerAccepted,
    'Closed' => offerClosed,
    _ => id,
  };

  String notifLabel(String id) => switch (id) {
    'Replies' => notifReplies,
    'RSVP reminders' => notifRsvp,
    'Booking updates' => notifBookings,
    'Nearby news' => notifNews,
    'Push' => notifPush,
    'Email' => email,
    'In app' => notifInApp,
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

  /// `Sat 7:05 am`, the way event times are written.
  String eventTime(DateTime d) => eventTimeParts(d, d.hour < 12 ? 'am' : 'pm');
}

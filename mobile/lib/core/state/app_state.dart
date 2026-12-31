import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;

import '../mock/mock_data.dart';

/// App-wide UI state shared across screens. Replaced by repositories/providers
/// when Supabase is wired in (docs/ARCHITECTURE.md).

/// Light by default, as in the prototype. The header toggle flips it.
final themeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

/// Discovery radius in km. Set by the sun on Home, onboarding and the radius sheet.
final radiusKm = ValueNotifier<int>(5);

/// Selected bottom tab and Explore segment, so any screen can jump to them.
final homeTab = ValueNotifier<int>(0);
final exploreSegment = ValueNotifier<int>(0);

/// In-memory sample data; every change goes through [update].
final store = AppStore();

/// Rebuild trigger for screens that depend on data and radius.
final appListenable = Listenable.merge([store, radiusKm]);

class AppStore extends ChangeNotifier {
  final posts = samplePosts();
  final helps = sampleHelps();
  final events = sampleEvents();
  final services = sampleServices();
  final chats = sampleChats();
  final notifs = sampleNotifs();
  final listings = sampleListings();
  final requests = sampleRequests();
  final order = MockOrder();

  /// Blocked neighbours: name to initials.
  final blocked = <String, String>{};

  // Profile
  String name = 'Amina Khan';
  String get initials => name
      .split(' ')
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0].toUpperCase())
      .join();
  String bio =
      'Dog walker, gardener, and always up for a Sunday cricket match.';
  String city = 'Lahore';
  String hood = 'Maple Park';

  /// Every on/off setting, by key. Missing means off.
  final flags = <String, bool>{
    'replies': true,
    'showEvents': true,
    'showRating': true,
    'quiet': true,
    for (final d in ['Mon', 'Tue', 'Thu', 'Fri', 'Sat']) 'avail.$d': true,
    'notif.Replies.Push': true,
    'notif.Replies.In app': true,
    'notif.RSVP reminders.Push': true,
    'notif.RSVP reminders.In app': true,
    'notif.Booking updates.Push': true,
    'notif.Booking updates.Email': true,
    'notif.Booking updates.In app': true,
    'notif.Nearby news.In app': true,
  };

  // Explore filters
  final serviceCats = <String>{};
  String servicePrice = 'Any'; // Any | Fixed price | Quote
  bool ratedOnly = false;
  final helpCats = <String>{};
  bool helpNewestFirst = true;

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  void toggle(String flag) =>
      update(() => flags[flag] = !(flags[flag] ?? false));

  void setOrder(OrderStatus s) => update(() => order.status = s);

  MockChat chat(String key) => chats.firstWhere((c) => c.key == key);

  bool isBlocked(String name) => blocked.containsKey(name);

  List<MockService> matchingServices() => services
      .where(
        (s) =>
            s.km <= radiusKm.value &&
            (serviceCats.isEmpty || serviceCats.contains(s.cat)) &&
            (servicePrice == 'Any' ||
                (servicePrice == 'Fixed price') == s.fixed) &&
            (!ratedOnly || s.rated),
      )
      .toList();

  List<MockHelp> matchingHelps() {
    final list = helps
        .where(
          (h) =>
              h.km <= radiusKm.value &&
              (helpCats.isEmpty || helpCats.contains(h.cat)),
        )
        .toList();
    if (!helpNewestFirst) {
      mergeSort(list, compare: (a, b) => a.km.compareTo(b.km));
    }
    return list;
  }

  List<MockEvent> nearbyEvents() =>
      events.where((e) => e.km <= radiusKm.value).toList();

  /// Everything within the radius as one list, nearest first (ties keep order).
  List<NearbyItem> nearby() {
    final all = <NearbyItem>[
      for (final p in posts)
        if (!isBlocked(p.who)) NearbyItem.post(p),
      for (final h in helps)
        if (!isBlocked(h.who)) NearbyItem.help(h),
      for (final e in events) NearbyItem.event(e),
    ].where((x) => x.km <= radiusKm.value).toList();
    mergeSort(all, compare: (a, b) => a.km.compareTo(b.km));
    return all;
  }

  /// Joins or leaves an event. Returns false when it is full.
  bool toggleRsvp(MockEvent e) {
    if (!e.rsvp && e.full) return false;
    update(() {
      e.going += e.rsvp ? -1 : 1;
      e.rsvp = !e.rsvp;
    });
    return true;
  }
}

/// One row on Home: a post, a help request or an event.
class NearbyItem {
  NearbyItem.post(MockPost p) : post = p, help = null, event = null;
  NearbyItem.help(MockHelp h) : post = null, help = h, event = null;
  NearbyItem.event(MockEvent e) : post = null, help = null, event = e;

  final MockPost? post;
  final MockHelp? help;
  final MockEvent? event;

  double get km => post?.km ?? help?.km ?? event!.km;
  String get title => post?.text ?? help?.title ?? event!.title;
  String get kind => post != null
      ? 'Post'
      : help != null
      ? 'Help'
      : 'Event';
}

/// `0.4`, `3.2`, `5`: no trailing `.0`.
String kmText(num km) =>
    km == km.roundToDouble() ? '${km.round()}' : km.toString();

/// `Rs 4,500`: all money is in PKR.
String pkr(num n) =>
    'Rs ${n.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',')}';

/// `Sat 3 Jan`.
String dayText(DateTime d) =>
    '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';

/// `Sat 7:05 am`, the way event times are written.
String eventTimeText(DateTime d) {
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  return '${_days[d.weekday - 1]} $hour:$minute ${d.hour < 12 ? 'am' : 'pm'}';
}

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

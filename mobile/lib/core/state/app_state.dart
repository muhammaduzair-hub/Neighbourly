import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show StringCharacters, ThemeMode;

import '../../features/events/data/event_repository.dart';
import '../../features/explore/data/help_repository.dart';
import '../../features/explore/data/service_repository.dart';
import '../../features/explore/nearby_store.dart';
import '../../features/feed/data/feed_repository.dart';
import '../../features/feed/feed_store.dart';
import '../../features/messages/data/chat_repository.dart';
import '../../features/profile/data/profile_repository.dart';

/// App-wide UI state shared across screens. The data comes from Supabase, see
/// session.dart.

/// Light by default, as in the prototype. The header toggle flips it.
final themeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

/// Discovery radius in km. Set by the sun on Home, onboarding and the radius sheet.
final radiusKm = ValueNotifier<int>(5);

/// Selected bottom tab and Explore segment, so any screen can jump to them.
final homeTab = ValueNotifier<int>(0);
final exploreSegment = ValueNotifier<int>(0);

/// The own profile and the filters; every change goes through [update].
final store = AppStore();

/// Rebuild trigger for screens that depend on data and radius.
final appListenable = Listenable.merge([
  store,
  radiusKm,
  feedStore,
  nearbyStore,
]);

String initialsOf(String name) => name
    .split(' ')
    .where((w) => w.isNotEmpty)
    .take(2)
    // Not w[0]: that cuts an emoji in half.
    .map((w) => w.characters.first.toUpperCase())
    .join();

class AppStore extends ChangeNotifier {
  /// Blocked neighbours: id to name.
  final blocked = <String, String>{};

  /// Muted neighbours: id to name.
  final muted = <String, String>{};

  // Profile, filled by startSession. Empty until [profileLoaded].
  bool profileLoaded = false;
  String name = '';

  /// The name neighbours see, on what I share.
  String shownName = '';
  String get initials => initialsOf(name);
  String bio = '';
  String city = '';
  String hood = '';

  /// Path of the profile picture.
  String? avatar;
  int memberSince = DateTime.now().year;

  /// Days I take bookings as a provider, 1 is Monday.
  Set<int> workDays = {};

  /// Whether the account has an area. Without one nothing is near it.
  bool hasArea = false;

  /// The switches that are kept on the server, see saveSetting in
  /// session.dart.
  static final savedFlags = [
    'showEvents',
    'fullName',
    'showRating',
    'contactPhone',
    'contactEmail',
    for (final kind in newsKinds) 'news.$kind',
  ];

  /// Every on/off setting, by key. Missing means off.
  final flags = <String, bool>{};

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

  List<Service> matchingServices() => nearbyStore.services
      .where(
        (s) =>
            s.active &&
            s.km <= radiusKm.value &&
            (serviceCats.isEmpty || serviceCats.contains(s.category)) &&
            (servicePrice == 'Any' ||
                (servicePrice == 'Fixed price') == (s.price != null)) &&
            (!ratedOnly || (s.rating ?? 0) >= 4),
      )
      .toList();

  /// By age or by distance. The ones I offered on stay, whatever the radius.
  List<HelpRequest> matchingHelps() {
    final list = nearbyStore.help
        .where(
          (h) =>
              (h.km <= radiusKm.value || h.offered) &&
              (helpCats.isEmpty || helpCats.contains(h.category)),
        )
        .toList();
    if (!helpNewestFirst) {
      mergeSort(list, compare: (a, b) => a.km.compareTo(b.km));
    }
    return list;
  }

  /// Soonest first. The ones I joined stay, whatever the radius.
  List<NearbyEvent> nearbyEvents() => [
    for (final e in nearbyStore.events)
      if (!e.over && (e.km <= radiusKm.value || e.place > 0)) e,
  ];

  /// Everything within the radius as one list, nearest first (ties keep order).
  List<NearbyItem> nearby() {
    final all = <NearbyItem>[
      for (final p in feedStore.posts) NearbyItem.post(p),
      for (final h in nearbyStore.help)
        if (!h.resolved) NearbyItem.help(h),
      for (final e in nearbyStore.events)
        if (!e.cancelled && !e.over) NearbyItem.event(e),
    ].where((x) => x.km <= radiusKm.value).toList();
    mergeSort(all, compare: (a, b) => a.km.compareTo(b.km));
    return all;
  }

  /// Others who shared something within the radius, nearest first, each with
  /// one item to start a conversation from. Not simply everyone in the area:
  /// that would tell where people live who never posted.
  List<NearbyItem> neighbours() {
    final found = <String, NearbyItem>{};
    for (final x in nearby()) {
      if (x.mine) continue;
      final old = found[x.personId];
      // A request or an event says more about someone than a post.
      if (old == null || (old.post != null && x.post == null)) {
        found[x.personId] = x;
      }
    }
    return [...found.values];
  }
}

/// One row on Home: a post, a help request or an event.
class NearbyItem {
  NearbyItem.post(Post p) : post = p, help = null, event = null;
  NearbyItem.help(HelpRequest h) : post = null, help = h, event = null;
  NearbyItem.event(NearbyEvent e) : post = null, help = null, event = e;

  final Post? post;
  final HelpRequest? help;
  final NearbyEvent? event;

  double get km => post?.km ?? help?.km ?? event!.km;
  bool get mine => post?.mine ?? help?.mine ?? event!.mine;

  /// Who shared it.
  String get personId => post?.authorId ?? help?.authorId ?? event!.hostId;
  String get who => post?.who ?? help?.who ?? event!.host;
  String? get avatar => post?.avatar ?? help?.avatar;

  ChatAbout get about => post != null
      ? ChatAbout('post', post!.id, title)
      : help != null
      ? ChatAbout('help', help!.id, title)
      : ChatAbout('event', event!.id, title);
  String get title => post?.text ?? help?.title ?? event!.title;
}

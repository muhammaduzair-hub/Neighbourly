import 'dart:async';
import 'dart:typed_data';

import '../../features/auth/data/auth_repository.dart';
import '../../features/explore/nearby_store.dart';
import '../../features/feed/feed_store.dart';
import '../../features/messages/activity_store.dart';
import '../../features/messages/chat_store.dart';
import '../../features/orders/data/order_repository.dart';
import '../../features/orders/order_store.dart';
import '../../features/profile/data/profile_repository.dart';
import '../data/area.dart';
import '../data/failure.dart';
import '../data/photos.dart';
import 'app_state.dart';

/// Connects the signed-in account to [store], [radiusKm] and the lists of
/// what is nearby, of conversations, of activity and of orders.

const _defaultRadius = 5;
int _savedRadius = _defaultRadius;
Timer? _radiusTimer;

/// Goes up when a session starts or ends, so a slow answer for one account
/// never shows up in the next.
int _session = 0;

/// Goes up with every sign-out, for work that must not reach the next account.
int get signOuts => _signOuts;
int _signOuts = 0;

void _setStatus({bool loading = false, bool failed = false}) {
  feedStore.setStatus(loading: loading, failed: failed);
  nearbyStore.setStatus(loading: loading, failed: failed);
  chatStore.setStatus(loading: loading, failed: failed);
  activityStore.setStatus(loading: loading, failed: failed);
  orderStore.setStatus(loading: loading, failed: failed);
}

Future<bool> _loadLists() async {
  final ok = await Future.wait([
    feedStore.load(),
    nearbyStore.load(),
    chatStore.load(),
    activityStore.load(),
    orderStore.load(),
  ]);
  return ok.every((x) => x);
}

/// Loads the profile, then posts, what is nearby, conversations, activity and
/// orders.
/// False when something could not be loaded.
Future<bool> startSession() async {
  final session = ++_session;
  store.update(() => store.name = auth.name ?? store.name);
  _setStatus(loading: true);
  final Profile p;
  final Map<String, String> blocked, muted;
  try {
    [
      p as Profile,
      blocked as Map<String, String>,
      muted as Map<String, String>,
    ] = await Future.wait<Object>([
      profiles.load(),
      profiles.blocked(),
      profiles.muted(),
    ]);
  } on Failure {
    if (session == _session) _setStatus(failed: true);
    return false;
  }
  if (session != _session) return true;
  // Chosen while this was loading, or before an earlier try failed.
  final chosen = radiusKm.value != _savedRadius;
  _savedRadius = p.radiusKm;
  _savedFlags = {...p.settings};
  radiusKm.removeListener(_radiusChanged);
  if (!chosen) radiusKm.value = p.radiusKm;
  radiusKm.addListener(_radiusChanged);
  _radiusChanged();
  store.update(() {
    store
      ..name = p.name
      ..shownName = p.shownName
      ..bio = p.bio
      ..city = p.city
      ..hood = p.hood
      ..avatar = p.avatar
      ..flags.addAll(p.settings)
      ..memberSince = p.memberSince
      ..workDays = p.workDays
      ..hasArea = p.hasArea
      ..profileLoaded = true
      ..blocked.clear()
      ..blocked.addAll(blocked)
      ..muted.clear()
      ..muted.addAll(muted);
  });
  chatStore.listen();
  activityStore.listen();
  orderStore.listen();
  // Nobody waits for this; the next start tries again.
  unawaited(
    photos.removeUnused().catchError((_) {}, test: (e) => e is Failure),
  );
  return _loadLists();
}

/// Forgets everything about the account on this phone.
void endSession() {
  _session++;
  _signOuts++;
  _waiting.clear();
  _radiusTimer?.cancel();
  radiusKm
    ..removeListener(_radiusChanged)
    ..value = _defaultRadius;
  _savedRadius = _defaultRadius;
  feedStore.clear();
  nearbyStore.clear();
  chatStore.clear();
  activityStore.clear();
  orderStore.clear();
  store.update(() {
    store
      ..name = ''
      ..shownName = ''
      ..bio = ''
      ..city = ''
      ..hood = ''
      ..avatar = null
      ..hasArea = false
      ..workDays = {}
      ..profileLoaded = false
      ..flags.removeWhere((f, _) => AppStore.savedFlags.contains(f))
      ..blocked.clear()
      ..muted.clear()
      ..serviceCats.clear()
      ..servicePrice = 'Any'
      ..ratedOnly = false
      ..helpCats.clear()
      ..helpNewestFirst = true;
  });
}

/// The sun and the sliders move in small steps; saves once they rest.
void _radiusChanged() {
  _radiusTimer?.cancel();
  if (radiusKm.value == _savedRadius) return;
  _radiusTimer = Timer(const Duration(milliseconds: 500), refreshFeed);
}

/// Loads all lists again, first finishing whatever did not get through before.
Future<bool> refreshFeed() async {
  if (!store.profileLoaded) return startSession();
  final session = _session;
  final km = radiusKm.value;
  if (km != _savedRadius) {
    try {
      await profiles.saveRadius(km);
    } on Failure {
      if (session == _session) _setStatus(failed: true);
      return false;
    }
    if (session != _session) return true;
    _savedRadius = km;
  }
  return _loadLists();
}

/// Runs [save], then [show] with its result. Not after a sign-out: what is on
/// screen can belong to the next person by then.
Future<void> _saved<T>(Future<T> save, void Function(T) show) async {
  final outs = _signOuts;
  final result = await save;
  if (outs == _signOuts) show(result);
}

Future<void> saveProfile({
  required String name,
  required String bio,
  required String city,
  required String hood,
}) => _saved(
  profiles.save(name: name, bio: bio, city: city, hood: hood),
  (shown) => store.update(() {
    store
      ..name = name
      ..shownName = shown
      ..bio = bio
      ..city = city
      ..hood = hood;
  }),
);

/// The save that is still running, if any.
Future<void>? _saving;

/// The switches as the server has them, and how many saves each one waits for.
var _savedFlags = <String, bool>{};
final _waiting = <String, int>{};

/// Flips one of [AppStore.savedFlags]. Shows at once and goes back to what was
/// saved when it fails.
Future<void> toggleSetting(String flag) async {
  // All switches are saved together, so unknown ones would be overwritten.
  if (!store.profileLoaded) throw Failure.offline;
  store.toggle(flag);
  _waiting[flag] = (_waiting[flag] ?? 0) + 1;
  final saved = _saveSettings(flag, _saving);
  final done = _saving = saved.catchError((_) {});
  done.whenComplete(() {
    if (_saving == done) _saving = null;
  });
  return saved;
}

/// One after the other, so the last change wins.
Future<void> _saveSettings(String flag, Future<void>? before) async {
  final session = _session;
  if (before != null) await before;
  if (session != _session) return;
  final sent = {
    for (final f in AppStore.savedFlags) f: store.flags[f] ?? false,
  };
  var last = false;
  try {
    final shown = await profiles.saveSettings(sent);
    if (session != _session) return;
    _savedFlags = sent;
    store.update(() => store.shownName = shown);
  } on Failure {
    // When it was tapped again since, the save of that tap decides.
    last = session == _session && _waiting[flag] == 1;
    rethrow;
  } finally {
    if (session == _session) _waiting[flag] = _waiting[flag]! - 1;
    if (last) {
      store.update(() => store.flags[flag] = _savedFlags[flag] ?? false);
    }
  }
}

Future<void> saveWorkDays(Set<int> days) => _saved(
  profiles.saveWorkDays(days),
  (_) => store.update(() => store.workDays = days),
);

/// Deletes the account with everything in it. The photos go first: when that
/// fails, the account is still there to try again. Those of something reported
/// can only go after it.
Future<void> deleteAccount() async {
  // The database refuses this too, but by then the photos would be gone.
  final open = (await orderData.mine()).any((o) => o.status.agreed);
  if (open) throw Failure.openOrders;
  final all = await photos.removeAll();
  await profiles.deleteAccount();
  if (!all) await photos.removeAll();
}

/// Replaces the profile picture, or removes it when [jpeg] is null.
Future<void> saveAvatar(Uint8List? jpeg) async {
  final outs = _signOuts;
  final old = store.avatar;
  final path = jpeg == null ? null : await photos.upload(jpeg);
  if (outs != _signOuts) return;
  await profiles.saveAvatar(path);
  if (outs != _signOuts) return;
  store.update(() => store.avatar = path);
  if (old != null) {
    // Nobody can see the old one any more, so a failure here can wait.
    unawaited(photos.remove(old).catchError((_) {}, test: (e) => e is Failure));
  }
}

/// Reads the phone's area and saves it. Throws an [AreaProblem] or [Failure].
Future<void> useCurrentArea() async {
  final outs = _signOuts;
  final area = await readArea();
  if (outs != _signOuts) return;
  await _saved(profiles.saveArea(area), (_) {
    store.update(() => store.hasArea = true);
    unawaited(refreshFeed());
  });
}

Future<void> blockPerson(String id, String name) =>
    _saved(profiles.block(id), (_) {
      store.update(() => store.blocked[id] = name);
      feedStore.hideAuthor(id);
      nearbyStore.hideAuthor(id);
      chatStore.hidePerson(id);
      unawaited(activityStore.load());
      // The block freed places at events.
      unawaited(nearbyStore.load());
    });

Future<void> mutePerson(String id, String name, {int? hours}) => _saved(
  profiles.mute(id, hours: hours),
  (_) => store.update(() => store.muted[id] = name),
);

Future<void> unmutePerson(String id) => _saved(
  profiles.unmute(id),
  (_) => store.update(() => store.muted.remove(id)),
);

Future<void> unblockPerson(String id, String name) =>
    _saved(profiles.unblock(id), (_) {
      store.update(() => store.blocked.remove(id));
      unawaited(refreshFeed());
    });

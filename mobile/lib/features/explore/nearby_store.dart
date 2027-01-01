import 'package:flutter/foundation.dart';

import '../../core/data/failure.dart';
import '../events/data/event_repository.dart';
import 'data/help_repository.dart';
import 'data/service_repository.dart';

final nearbyStore = NearbyStore();

/// Services and help requests, newest first, and events, soonest first. After a change the
/// screens load the item again, so the counts and places are the server's.
class NearbyStore extends ChangeNotifier {
  List<HelpRequest> help = [];
  List<NearbyEvent> events = [];

  /// With all of my own, also the hidden ones.
  List<Service> services = [];
  bool loading = false;
  bool failed = false;

  /// Goes up with every fresh load, so late answers to older ones are dropped.
  int _run = 0;

  /// Goes up with every change, so an answer from before it is asked for again.
  int _changes = 0;

  void setStatus({bool loading = false, bool failed = false}) {
    this.loading = loading;
    this.failed = failed;
    notifyListeners();
  }

  /// What is on screen stays until the new lists arrive.
  Future<bool> load() async {
    final run = ++_run;
    setStatus(loading: true);
    try {
      int before;
      late List<Object> lists;
      do {
        before = _changes;
        lists = await Future.wait<Object>([
          helpData.nearby(),
          eventData.nearby(),
          serviceData.nearby(),
        ]);
        if (run != _run) return true;
      } while (before != _changes);
      help = lists[0] as List<HelpRequest>;
      events = lists[1] as List<NearbyEvent>;
      services = lists[2] as List<Service>;
      setStatus();
      return true;
    } on Failure {
      if (run == _run) setStatus(failed: true);
      return false;
    }
  }

  void clear() {
    _run++;
    help = [];
    events = [];
    services = [];
    setStatus();
  }

  HelpRequest? helpById(String id) => help.where((x) => x.id == id).firstOrNull;
  NearbyEvent? eventById(String id) =>
      events.where((x) => x.id == id).firstOrNull;

  Service? serviceById(String? id) =>
      services.where((x) => x.id == id).firstOrNull;
  List<Service> get myServices => [
    for (final s in services)
      if (s.mine) s,
  ];

  /// Loads the services again, after a change to one of mine.
  Future<void> syncServices() async {
    final run = _run;
    _changes++;
    final list = await serviceData.nearby();
    if (run != _run) return;
    services = list;
    notifyListeners();
  }

  /// Loads one request again. False when it is gone.
  Future<bool> syncHelp(String id) async {
    final run = _run;
    _changes++;
    final x = await helpData.one(id);
    if (run != _run) return x != null;
    final i = help.indexWhere((h) => h.id == id);
    help = [
      if (i < 0) ?x,
      for (final h in help) h.id == id ? x : h,
    ].nonNulls.toList();
    notifyListeners();
    return x != null;
  }

  /// Loads one event again. False when it is gone.
  Future<bool> syncEvent(String id) async {
    final run = _run;
    _changes++;
    final x = await eventData.one(id);
    if (run != _run) return x != null;
    events = [
      for (final e in events)
        if (e.id != id) e,
      ?x,
    ]..sort((a, b) => a.at.compareTo(b.at));
    notifyListeners();
    return x != null;
  }

  void hideAuthor(String id) {
    _changes++;
    help = [
      for (final h in help)
        if (h.authorId != id) h,
    ];
    events = [
      for (final e in events)
        if (e.hostId != id) e,
    ];
    services = [
      for (final s in services)
        if (s.providerId != id) s,
    ];
    notifyListeners();
  }
}

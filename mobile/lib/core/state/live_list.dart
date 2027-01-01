import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/failure.dart';

/// A list that loads again whenever the server says that something changed.
abstract class LiveList<T> extends ChangeNotifier {
  List<T> items = [];
  bool loading = false;
  bool failed = false;

  /// Whether [items] came from the server.
  bool loaded = false;

  /// Loads are numbered, so an answer never replaces a newer one.
  int _asked = 0;
  int _shown = 0;
  StreamSubscription<void>? _live;

  @protected
  Future<List<T>> fetch();

  @protected
  Stream<void> changes();

  void setStatus({bool loading = false, bool failed = false}) {
    this.loading = loading;
    this.failed = failed;
    notifyListeners();
  }

  /// Follows changes until [clear].
  void listen() {
    _live?.cancel();
    _live = changes().listen((_) => load());
  }

  /// What is on screen stays until the new list arrives.
  Future<bool> load() async {
    final run = ++_asked;
    if (!loaded) setStatus(loading: true);
    List<T>? list;
    try {
      list = await fetch();
    } on Failure {
      list = null;
    }
    if (run <= _shown) return true;
    if (list != null) {
      _shown = run;
      items = list;
      loaded = true;
    }
    if (list != null || run == _asked) setStatus(failed: list == null);
    return list != null;
  }

  /// Shows [list] and drops the answers still on their way.
  @protected
  void replace(List<T> list) {
    _shown = _asked;
    items = list;
    notifyListeners();
  }

  void clear() {
    _live?.cancel();
    _live = null;
    loaded = false;
    loading = false;
    failed = false;
    replace([]);
  }
}

import 'package:flutter/foundation.dart';

import '../../core/data/failure.dart';
import 'data/feed_repository.dart';

final feedStore = FeedStore();

/// The loaded part of the feed, newest first. Changes throw a [Failure] for
/// the screen to explain.
class FeedStore extends ChangeNotifier {
  List<Post> posts = [];
  bool loading = false;
  bool failed = false;
  bool hasMore = false;

  /// Goes up with every fresh load, so late answers to older ones are dropped.
  int _run = 0;

  /// Goes up with every change, so an answer from before it is asked for again.
  int _changes = 0;

  /// Posts with a like, or a save, on its way.
  final _liking = <String>{}, _saving = <String>{};

  void _changed() {
    _changes++;
    notifyListeners();
  }

  /// The post with its copies: lists, and every refresh, have their own.
  Set<Post> _copies(Post post) => {
    post,
    ...posts.where((p) => p.id == post.id),
  };

  /// For waiting on, or missing, something the feed depends on.
  void setStatus({bool loading = false, bool failed = false}) {
    this.loading = loading;
    this.failed = failed;
    notifyListeners();
  }

  /// Loads the first page. The posts on screen stay until it arrives.
  Future<bool> load() => _fetch(++_run, null);

  Future<void> loadMore() async {
    if (loading || failed || !hasMore || posts.isEmpty) return;
    await _fetch(_run, posts.last);
  }

  Future<bool> _fetch(int run, Post? after) async {
    setStatus(loading: true);
    List<Post>? page;
    int before;
    do {
      before = _changes;
      try {
        page = await feed.page(after: after);
      } on Failure {
        page = null;
      }
      if (run != _run) return true;
    } while (page != null && before != _changes);
    if (page != null) {
      posts = [if (after != null) ...posts, ...page];
      hasMore = page.length == FeedRepository.pageSize;
    }
    setStatus(failed: page == null);
    return page != null;
  }

  void clear() {
    _run++;
    posts = [];
    hasMore = false;
    setStatus();
  }

  Future<void> publish(
    String who,
    String text, [
    List<String> media = const [],
    String? key,
  ]) async {
    final post = await feed.publish(who, text, media, key);
    // A second try can find the post of the first one.
    posts
      ..removeWhere((p) => p.id == post.id)
      ..insert(0, post);
    _changed();
  }

  Future<void> edit(Post post, String text) async {
    await feed.edit(post.id, text);
    for (final p in _copies(post)) {
      p
        ..text = text
        ..edited = true;
    }
    _changed();
  }

  Future<void> delete(Post post) async {
    await feed.delete(post.id);
    posts.removeWhere((p) => p.id == post.id);
    _changed();
  }

  /// Shows at once and goes back when it fails.
  Future<void> toggleLike(Post post) async {
    if (!_liking.add(post.id)) return;
    final on = !post.liked;
    void show(bool liked) {
      for (final p in _copies(post)) {
        if (p.liked == liked) continue;
        p
          ..liked = liked
          ..likes += liked ? 1 : -1;
      }
      _changed();
    }

    show(on);
    try {
      await feed.setLike(post.id, on: on);
      show(on); // on copies that came meanwhile
    } on Failure {
      show(!on);
      rethrow;
    } finally {
      _liking.remove(post.id);
    }
  }

  /// False when nothing was done, because the last tap is still on its way.
  Future<bool> toggleSaved(Post post) async {
    if (!_saving.add(post.id)) return false;
    final on = !post.saved;
    try {
      await feed.setSaved(post.id, on: on);
    } finally {
      _saving.remove(post.id);
    }
    for (final p in _copies(post)) {
      p.saved = on;
    }
    _changed();
    return true;
  }

  void countComments(Post post, int count) {
    for (final p in _copies(post)) {
      p.comments = count;
    }
    _changed();
  }

  void hideAuthor(String id) {
    posts.removeWhere((p) => p.authorId == id);
    _changed();
  }
}

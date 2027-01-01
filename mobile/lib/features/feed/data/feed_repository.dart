import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/failure.dart';
import '../../../core/data/once.dart';

class Post {
  Post({
    required this.id,
    required this.authorId,
    required this.who,
    required this.text,
    required this.at,
    this.cursor = '',
    this.avatar,
    this.media = const [],
    this.km = 0,
    this.likes = 0,
    this.comments = 0,
    this.liked = false,
    this.saved = false,
    this.edited = false,
    this.mine = false,
  });

  final String id;
  final String authorId;
  final String who;
  final DateTime at;

  /// The server's own text for [at], to load the page after this post. It has
  /// microseconds that must not be lost.
  final String cursor;
  final double km;

  /// Paths of the author's picture and of the photos.
  final String? avatar;
  final List<String> media;
  final bool mine;
  String text;
  int likes;
  int comments;
  bool liked;
  bool saved;
  bool edited;

  /// The server refuses edits after 24 hours.
  bool get canEdit =>
      mine && DateTime.now().difference(at) < const Duration(hours: 24);
}

class PostComment {
  const PostComment({
    required this.id,
    required this.who,
    required this.text,
    this.mine = false,
  });

  final String id;
  final String who;
  final String text;
  final bool mine;
}

/// Set by initBackend. Tests put a fake here.
late FeedRepository feed;

/// Posts, likes, comments and reports. The database decides what is near.
class FeedRepository {
  FeedRepository(this._db);

  static const pageSize = 20;

  final SupabaseClient _db;

  /// Newest posts within the saved radius, or the ones older than [after].
  Future<List<Post>> page({Post? after}) => guard(() async {
    final me = _db.me;
    var query = _db.from('feed_posts').select();
    if (after != null) {
      final at = '"${after.cursor}"';
      query = query.or(
        'created_at.lt.$at,and(created_at.eq.$at,id.gt.${after.id})',
      );
    }
    final rows = await query
        .order('created_at')
        .order('id', ascending: true)
        .limit(pageSize);
    return [for (final r in rows) _read(r, me)];
  });

  /// Null when it was deleted or is no longer visible to me.
  Future<Post?> one(String id) => guard(() async {
    final r = await _db.from('feed_posts').select().eq('id', id).maybeSingle();
    return r == null ? null : _read(r, _db.me);
  });

  static Post _read(Map<String, dynamic> r, String me) => Post(
    id: r['id'] as String,
    authorId: r['author_id'] as String,
    who: r['author_name'] as String,
    text: r['body'] as String,
    at: DateTime.parse(r['created_at'] as String),
    cursor: r['created_at'] as String,
    km: (r['distance_km'] as num).toDouble(),
    avatar: r['author_avatar'] as String?,
    media: List.from(r['media_paths'] as List),
    likes: r['like_count'] as int,
    comments: r['comment_count'] as int,
    liked: r['liked'] as bool,
    saved: r['saved'] as bool,
    edited: r['edited_at'] != null,
    mine: r['author_id'] == me,
  );

  /// Publishing again with the same [key] adds nothing, see [RetryId].
  Future<Post> publish(
    String who,
    String text, [
    List<String> media = const [],
    String? key,
  ]) => guard(() async {
    final me = _db.me;
    final r = await _db.insertOnce('posts', {
      'id': key ?? newId(),
      'author_id': me,
      'body': text,
      'media_paths': media,
    }, columns: 'id, created_at');
    return Post(
      id: r['id'] as String,
      authorId: me,
      who: who,
      text: text,
      media: media,
      at: DateTime.parse(r['created_at'] as String),
      cursor: r['created_at'] as String,
      mine: true,
    );
  });

  Future<void> edit(String id, String text) =>
      guard(() => _db.from('posts').update({'body': text}).eq('id', id));

  Future<void> delete(String id) => _softDelete('posts', id);

  Future<void> _softDelete(String table, String id) => guard(
    () => _db
        .from(table)
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id),
  );

  Future<void> setLike(String id, {required bool on}) => guard(
    () => on
        ? _db.from('post_likes').upsert({
            'post_id': id,
            'user_id': _db.me,
          }, ignoreDuplicates: true)
        : _db
              .from('post_likes')
              .delete()
              .eq('post_id', id)
              .eq('user_id', _db.me),
  );

  Future<void> setSaved(String id, {required bool on}) => guard(
    () => on
        ? _db.from('saved_posts').upsert({
            'post_id': id,
          }, ignoreDuplicates: true)
        : _db.from('saved_posts').delete().eq('post_id', id),
  );

  /// The posts I saved that I can still see, newest first.
  // ponytail: the newest 100; page them when someone saves more.
  Future<List<Post>> saved() => guard(() async {
    final rows = await _db
        .from('feed_posts')
        .select()
        .eq('saved', true)
        .order('created_at')
        .limit(100);
    return [for (final r in rows) _read(r, _db.me)];
  });

  // ponytail: the first 200 comments; page them when a post gets that many.
  Future<List<PostComment>> comments(String postId) => guard(() async {
    final me = _db.me;
    final rows = await _db
        .from('feed_comments')
        .select('id, author_id, author_name, body')
        .eq('post_id', postId)
        .order('created_at', ascending: true)
        .limit(200);
    return [
      for (final r in rows)
        PostComment(
          id: r['id'] as String,
          who: r['author_name'] as String,
          text: r['body'] as String,
          mine: r['author_id'] == me,
        ),
    ];
  });

  Future<PostComment> addComment(
    String postId,
    String who,
    String text, [
    String? key,
  ]) => guard(() async {
    final r = await _db.insertOnce('post_comments', {
      'id': key ?? newId(),
      'post_id': postId,
      'author_id': _db.me,
      'body': text,
    });
    return PostComment(id: r['id'] as String, who: who, text: text, mine: true);
  });

  Future<void> deleteComment(String id) => _softDelete('post_comments', id);

  /// [type] is post, help, event, conversation or user. [reason] is spam,
  /// harassment, unsafe or other.
  /// Harmless when I reported it already.
  Future<void> report(String type, String id, String reason) => guard(() async {
    try {
      await _db.from('reports').insert({
        'target_type': type,
        'target_id': id,
        'reason': reason,
      });
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow; // unique_violation
    }
  });
}

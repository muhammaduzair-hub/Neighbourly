import 'package:flutter/material.dart';

import '../../../core/data/once.dart';
import '../../../core/data/failure.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../data/feed_repository.dart';
import '../feed_store.dart';

/// One post with its comments.
class PostPage extends StatefulWidget {
  const PostPage({super.key, required this.post});

  final Post post;

  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  /// Null while loading and after a failure.
  List<PostComment>? _comments;
  bool _failed = false;

  Post get _post => widget.post;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final comments = await feed.comments(_post.id);
      if (!mounted) return;
      setState(() => _comments = comments);
      // Written since the feed was loaded.
      if (comments.length > _post.comments) {
        feedStore.countComments(_post, comments.length);
      }
    } on Failure {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _retry() {
    setState(() => _failed = false);
    _load();
  }

  final _retryId = RetryId();

  /// Throws on failure, so the field gives the text back.
  Future<void> _send(String text) async {
    try {
      final comment = await feed.addComment(
        _post.id,
        store.shownName,
        text,
        _retryId.of(text),
      );
      _retryId.done();
      feedStore.countComments(_post, _post.comments + 1);
      if (!mounted) return;
      setState(() => _comments = [...?_comments, comment]);
      toast(context, context.l10n.commentPosted);
    } on Failure catch (f) {
      if (mounted) toast(context, context.l10n.failure(f));
      rethrow;
    }
  }

  Future<void> _delete(PostComment comment) async {
    try {
      await feed.deleteComment(comment.id);
      feedStore.countComments(_post, _post.comments - 1);
      if (mounted) setState(() => _comments?.remove(comment));
    } on Failure catch (f) {
      if (mounted) toast(context, context.l10n.failure(f));
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.muted;
    final comments = _comments;
    return ListenableBuilder(
      listenable: Listenable.merge([feedStore, store]),
      builder: (context, _) => SubPage(
        title: context.l10n.postNoun,
        children: [
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NPersonRow(
                  initials: initialsOf(_post.who),
                  name: _post.who,
                  photo: _post.mine ? store.avatar : _post.avatar,
                  meta: [
                    context.l10n.ago(_post.at),
                    if (!_post.mine) context.l10n.kmAway(_post.km),
                    if (_post.edited) context.l10n.edited,
                  ].join(' · '),
                ),
                const SizedBox(height: 12),
                NBody(_post.text, plain: true),
                const SizedBox(height: 12),
                if (_post.media.isNotEmpty) ...[
                  NPhotos(paths: _post.media, who: _post.who),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    NIcon(NIcons.heart, size: 16.9, color: muted),
                    const SizedBox(width: 3),
                    NMeta('${_post.likes} · '),
                    NIcon(NIcons.chat, size: 16.9, color: muted),
                    const SizedBox(width: 3),
                    NMeta('${_post.comments}'),
                  ],
                ),
              ],
            ),
          ),
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NName(context.l10n.comments),
                const SizedBox(height: 6),
                if (_failed)
                  NEmptyState(
                    message: context.l10n.commentsNotLoaded,
                    action: NButton.ghost(
                      label: context.l10n.tryAgain,
                      expand: false,
                      onPressed: _retry,
                    ),
                  )
                else if (comments == null)
                  const NLoading()
                else ...[
                  if (comments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: NMeta(context.l10n.noCommentsYet),
                    ),
                  for (final x in comments)
                    NComment(
                      who: x.who,
                      text: x.text,
                      onDelete: x.mine ? () => _delete(x) : null,
                    ),
                  const SizedBox(height: 10),
                  NInlineInput(
                    hint: context.l10n.addComment,
                    button: context.l10n.postAction,
                    maxLength: 500,
                    onSend: _send,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

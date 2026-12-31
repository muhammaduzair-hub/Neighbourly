import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';

/// One post with its comments.
class PostPage extends StatelessWidget {
  const PostPage({super.key, required this.post});

  final MockPost post;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.muted;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SubPage(
        title: context.l10n.postNoun,
        children: [
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NPersonRow(
                  initials: post.initials,
                  name: post.who,
                  meta: '${post.when} · ${context.l10n.kmAway(post.km)}',
                ),
                const SizedBox(height: 12),
                NBody(post.text),
                const SizedBox(height: 12),
                if (post.media) ...[const NMedia(), const SizedBox(height: 12)],
                Row(
                  children: [
                    NIcon(NIcons.heart, size: 16.9, color: muted),
                    const SizedBox(width: 3),
                    NMeta('${post.likes} · '),
                    NIcon(NIcons.chat, size: 16.9, color: muted),
                    const SizedBox(width: 3),
                    NMeta('${post.comments.length}'),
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
                if (post.comments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    child: NMeta(context.l10n.noCommentsYet),
                  ),
                for (final x in post.comments)
                  NComment(who: x.who, text: x.text),
                const SizedBox(height: 10),
                NInlineInput(
                  hint: context.l10n.addComment,
                  button: context.l10n.postAction,
                  onSend: (v) {
                    store.update(
                      () => post.comments.add(Comment(store.name, v)),
                    );
                    toast(context, context.l10n.commentPosted);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

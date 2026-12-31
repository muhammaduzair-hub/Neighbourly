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
        title: 'Post',
        children: [
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NPersonRow(
                  initials: post.initials,
                  name: post.who,
                  meta: '${post.when} · ${kmText(post.km)} km away',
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
                const NName('Comments'),
                const SizedBox(height: 6),
                if (post.comments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 13),
                    child: NMeta('No comments yet. Be the first to reply.'),
                  ),
                for (final x in post.comments)
                  NComment(who: x.who, text: x.text),
                const SizedBox(height: 10),
                NInlineInput(
                  hint: 'Add a comment',
                  button: 'Post',
                  onSend: (v) {
                    store.update(
                      () => post.comments.add(Comment(store.name, v)),
                    );
                    toast(context, 'Comment posted.');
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

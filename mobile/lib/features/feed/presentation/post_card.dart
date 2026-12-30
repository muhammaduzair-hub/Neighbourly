import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/widgets/app_widgets.dart';

/// Post card from prototype `renderFeed`: avatar, pill, body, media, actions.
class PostCard extends StatefulWidget {
  const PostCard({super.key, required this.post});

  final MockPost post;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late int _likes = widget.post.likes;
  bool _liked = false;

  void _toggleLike() {
    setState(() {
      _liked = !_liked;
      _likes += _liked ? 1 : -1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final p = widget.post;
    final muted = t.textTheme.bodySmall?.color ?? s.outline;
    final kindLabel = switch (p.kind) {
      'help' => 'Help',
      'event' => 'Event',
      _ => 'Tip',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                NAvatar(initials: p.initials),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.who,
                        style: t.textTheme.titleMedium?.copyWith(fontSize: 16),
                      ),
                      Text(
                        '${p.when} ago · ${p.km} km away'.toUpperCase(),
                        style: t.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                NBadge(label: kindLabel),
                const SizedBox(width: 6),
                NIconButton(
                  icon: Icons.more_horiz,
                  tooltip: 'More options for ${p.who}\'s post',
                  onPressed: () {},
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(p.text, style: t.textTheme.bodyMedium),
            if (p.media) ...[const SizedBox(height: 12), const NMedia()],
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton.icon(
                  onPressed: _toggleLike,
                  icon: Icon(
                    _liked ? Icons.favorite : Icons.favorite_border,
                    size: 18,
                  ),
                  label: Text('$_likes'),
                  style: TextButton.styleFrom(
                    foregroundColor: _liked ? s.secondary : muted,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: Text('${p.comments}'),
                  style: TextButton.styleFrom(foregroundColor: muted),
                ),
                TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: const Text('Share'),
                  style: TextButton.styleFrom(foregroundColor: muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

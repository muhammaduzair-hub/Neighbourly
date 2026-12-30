import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/radius_sheet.dart';
import 'post_card.dart';

/// Home feed (prototype `home` screen): radius chip, posts within the radius.
class FeedPage extends StatelessWidget {
  const FeedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const NTitle('Home'),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 16), child: NThemeToggle()),
        ],
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: radiusKm,
        builder: (context, km, _) {
          final posts = mockPosts.where((p) => p.km <= km).toList();
          return RefreshIndicator(
            onRefresh: () =>
                Future<void>.delayed(const Duration(milliseconds: 600)),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: NChip(
                    label: 'Within $km km · Change',
                    selected: true,
                    onTap: () => showRadiusSheet(context),
                  ),
                ),
                const SizedBox(height: 12),
                if (posts.isEmpty)
                  NEmptyState(
                    message: 'No posts within $km km yet.',
                    actionLabel: 'Widen your radius',
                    onAction: () => showRadiusSheet(context),
                  )
                else
                  for (final p in posts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: PostCard(key: ValueKey(p.who), post: p),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/radius_sheet.dart';
import '../../feed/presentation/post_card.dart';

/// Explore (prototype `explore` screen): search pill, segments, results.
class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  static const _segs = ['Services', 'Help', 'Events', 'People'];
  int _seg = 0;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final muted = t.textTheme.bodySmall?.color ?? t.colorScheme.outline;

    return Scaffold(
      appBar: AppBar(title: NTitle('Explore')),
      body: ValueListenableBuilder<int>(
        valueListenable: radiusKm,
        builder: (context, km, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () {},
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: t.colorScheme.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: t.colorScheme.outline),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search, size: 20, color: muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Search services, events and people',
                        style: TextStyle(color: muted, fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_segs[_seg]} within $km km'.toUpperCase(),
                    style: t.textTheme.labelSmall,
                  ),
                ),
                TextButton(onPressed: () {}, child: const Text('Filters')),
              ],
            ),
            NSegControl(
              options: _segs,
              selected: _seg,
              onChanged: (i) => setState(() => _seg = i),
            ),
            ..._results(km),
          ],
        ),
      ),
    );
  }

  List<Widget> _results(int km) {
    final items = switch (_seg) {
      0 => [
        for (final s in mockServices.where((s) => s.km <= km))
          Padding(
            key: ValueKey(s.name),
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    NAvatar(initials: s.name.substring(0, 2).toUpperCase()),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.name,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontSize: 16),
                          ),
                          Text(
                            '${s.cat} · ${s.km} km away'.toUpperCase(),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      s.price,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
      1 => [
        for (final p in mockPosts.where((p) => p.kind == 'help' && p.km <= km))
          Padding(
            key: ValueKey(p.who),
            padding: const EdgeInsets.only(bottom: 14),
            child: PostCard(post: p),
          ),
      ],
      2 => [
        for (final p in mockPosts.where((p) => p.kind == 'event' && p.km <= km))
          Padding(
            key: ValueKey(p.who),
            padding: const EdgeInsets.only(bottom: 14),
            child: PostCard(post: p),
          ),
      ],
      _ => [
        for (final c in mockChats.where((c) => c.km <= km))
          Padding(
            key: ValueKey(c.name),
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: NAvatar(initials: c.initials),
                title: Text(
                  c.name,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontSize: 16),
                ),
                subtitle: Text(
                  'Neighbour · ${c.km} km away'.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          ),
      ],
    };

    if (items.isEmpty) {
      return [
        NEmptyState(
          message: 'Nothing within $km km yet.',
          actionLabel: 'Widen your radius',
          onAction: () => showRadiusSheet(context),
        ),
      ];
    }
    return items;
  }
}

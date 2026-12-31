import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../create/presentation/composer_page.dart';
import '../../events/presentation/event_page.dart';
import '../../messages/presentation/chat_page.dart';
import 'help_page.dart';
import 'search_page.dart';
import 'service_page.dart';

/// Services, help requests, events and people within the radius.
class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

  static const helpCategories = ['Tools & DIY', 'Moving help', 'Plants & pets'];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appListenable, exploreSegment]),
      builder: (context, _) {
        final segment = exploreSegment.value;
        final km = radiusKm.value;
        final (count, body) = switch (segment) {
          0 => _services(context, km),
          1 => _help(context, km),
          2 => _events(context, km),
          _ => _people(context, km),
        };
        return TabScaffold(
          title: 'Explore',
          children: [
            const _SearchPill(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                NMeta(count),
                if (segment == 0 || segment == 2)
                  NLink(
                    'Filters',
                    onTap: () => openPage(context, const FiltersPage()),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            NSegControl(
              options: const ['Services', 'Help', 'Events', 'People'],
              selected: segment,
              onChanged: (i) => exploreSegment.value = i,
            ),
            ...body,
          ],
        );
      },
    );
  }

  (String, List<Widget>) _services(BuildContext context, int km) {
    final list = store.matchingServices();
    return (
      '${list.length} services within $km km',
      [
        if (list.isEmpty)
          NEmptyState(
            message: 'No services match these filters.',
            action: NButton.ghost(
              label: 'Change filters',
              onPressed: () => openPage(context, const FiltersPage()),
            ),
          )
        else
          _Panel([
            for (final s in list)
              _Row(
                tile: NIcon(categoryIcon(s.cat), size: 30),
                title: s.title,
                meta: '${s.area} · ${kmText(s.km)} km',
                pill: s.rating,
                price: s.price,
                action: 'Request',
                onAction: () =>
                    openPage(context, ServiceRequestPage(service: s)),
                onTap: () => openPage(context, ServicePage(service: s)),
              ),
          ]),
      ],
    );
  }

  (String, List<Widget>) _help(BuildContext context, int km) {
    final list = store.matchingHelps();
    return (
      '${list.length} open requests',
      [
        NChipRow(
          chips: [
            for (final cat in helpCategories)
              NChip(
                label: cat,
                selected: store.helpCats.contains(cat),
                onTap: () => store.update(
                  () => store.helpCats.remove(cat) || store.helpCats.add(cat),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const NMeta('Sort'),
              NLink(
                store.helpNewestFirst ? 'Newest' : 'Nearest',
                onTap: () => store.update(
                  () => store.helpNewestFirst = !store.helpNewestFirst,
                ),
              ),
            ],
          ),
        ),
        if (list.isEmpty)
          NEmptyState(
            message: 'No open requests within $km km.',
            action: NButton(
              label: 'Ask for help',
              onPressed: () =>
                  openPage(context, const ComposerPage(type: ComposeType.help)),
            ),
          )
        else
          _Panel([
            for (final h in list)
              _HelpRow(
                help: h,
                onTap: () => openPage(context, HelpPage(help: h)),
              ),
          ]),
      ],
    );
  }

  (String, List<Widget>) _events(BuildContext context, int km) {
    final list = store.nearbyEvents();
    return (
      '${list.length} events within $km km',
      [
        if (list.isNotEmpty)
          _Panel([
            for (final e in list)
              _Row(
                tile: _DateTile(e.when),
                title: e.title,
                meta: '${e.where} · ${kmText(e.km)} km',
                pill: e.visibility,
                price: 'Going: ${e.going} / ${e.limit}',
                action: e.rsvp ? 'Going' : 'RSVP',
                onAction: () => toggleRsvp(
                  context,
                  e,
                  joined: 'RSVP confirmed. Reminder set for 1 hour before.',
                ),
                onTap: () => openPage(context, EventPage(event: e)),
              ),
          ]),
      ],
    );
  }

  (String, List<Widget>) _people(BuildContext context, int km) {
    final list = [
      for (final p in samplePeople)
        if (p.km <= km) p,
    ];
    return (
      '${list.length} neighbours within $km km',
      [
        if (list.isNotEmpty)
          _Panel([
            for (final p in list)
              _Row(
                tile: _TileText(p.name.split(' ').map((w) => w[0]).join()),
                title: p.name,
                meta: '${p.about} · ${kmText(p.km)} km',
                pill: p.role,
                price: p.summary,
                action: 'Message',
                onAction: () =>
                    openPage(context, ChatPage(chat: store.chat(p.chat))),
              ),
          ]),
      ],
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        child: Press(
          onTap: () => openPage(context, const SearchPage()),
          radius: 24,
          child: Glass(
            radius: 99,
            raised: true,
            blur: 18,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              spacing: 10,
              children: [
                NIcon(NIcons.search, size: 19.5, color: c.muted),
                Expanded(
                  child: Text(
                    'Search services, events and people',
                    style: figtree(15, color: c.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// All results in one pane, with hairlines between the rows.
class _Panel extends StatelessWidget {
  const _Panel(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final line = BorderSide(color: context.colors.field, width: .5);
    return Glass(
      radius: 22,
      blur: 18,
      child: Column(
        children: [
          for (final (i, row) in rows.indexed)
            Stack(
              children: [
                row,
                if (i > 0)
                  Positioned(
                    top: 0,
                    left: 16,
                    right: 16,
                    child: DecoratedBox(
                      decoration: BoxDecoration(border: Border(top: line)),
                      child: const SizedBox(height: 1),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Row skeleton: 36 px leading tile, then the content.
class _RowFrame extends StatelessWidget {
  const _RowFrame({required this.tile, required this.child, this.onTap});

  final Widget tile;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          ExcludeSemantics(
            child: SizedBox(width: 36, height: 52, child: Center(child: tile)),
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.tile,
    required this.title,
    required this.meta,
    required this.pill,
    required this.price,
    required this.action,
    required this.onAction,
    this.onTap,
  });

  final Widget tile;
  final String title;
  final String meta;
  final String pill;
  final String price;
  final String action;
  final VoidCallback onAction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return _RowFrame(
      tile: tile,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [NName(title), NMeta(meta)],
                ),
              ),
              NPill(pill),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: Text(
                  price,
                  style: figtree(
                    16,
                    w: 700,
                    color: context.colors.text,
                    tabular: true,
                  ),
                ),
              ),
              NButton(label: action, small: true, onPressed: onAction),
            ],
          ),
        ],
      ),
    );
  }
}

class _HelpRow extends StatelessWidget {
  const _HelpRow({required this.help, required this.onTap});

  final MockHelp help;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = help.responses.length;
    return _RowFrame(
      tile: NIcon(categoryIcon(help.cat), size: 30),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              NPill(help.cat),
              NPill(help.resolved ? 'Resolved' : 'Open'),
            ],
          ),
          const SizedBox(height: 8),
          NName(help.title),
          NMeta(
            '${kmText(help.km)} km away · ${help.when} · $n response${n == 1 ? '' : 's'}',
          ),
        ],
      ),
    );
  }
}

/// Weekday above the time.
class _DateTile extends StatelessWidget {
  const _DateTile(this.when);

  final String when;

  @override
  Widget build(BuildContext context) {
    final parts = when.split(' ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TileText(parts.first),
        if (parts.length > 1)
          Text(
            parts[1],
            softWrap: false,
            overflow: TextOverflow.visible,
            style: figtree(15, w: 700, lh: 1.1, color: context.colors.text),
          ),
      ],
    );
  }
}

class _TileText extends StatelessWidget {
  const _TileText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    softWrap: false,
    style: figtree(12, w: 600, lh: 1.1, color: context.colors.text),
  );
}

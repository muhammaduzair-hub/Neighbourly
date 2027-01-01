import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/state/app_state.dart';
import '../../../core/state/session.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../create/presentation/composer_page.dart';
import '../../events/data/event_repository.dart';
import '../../events/presentation/event_page.dart';
import '../../messages/presentation/chat_page.dart';
import '../data/help_repository.dart';
import '../nearby_store.dart';
import 'help_page.dart';
import 'search_page.dart';
import 'service_page.dart';

/// Services, help requests, events and people within the radius.
class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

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
          title: context.l10n.explore,
          onRefresh: refreshFeed,
          children: [
            const _SearchPill(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: NMeta(count)),
                if (segment == 0)
                  NLink(
                    context.l10n.filters,
                    onTap: () => openPage(context, const FiltersPage()),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            NSegControl(
              options: [
                context.l10n.services,
                context.l10n.help,
                context.l10n.events,
                context.l10n.people,
              ],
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
      context.l10n.servicesWithin(list.length, km),
      [
        if (nearbyStore.services.isEmpty && _problem(context) != null)
          _problem(context)!
        else if (list.isEmpty)
          NEmptyState(
            message: context.l10n.noServicesMatch,
            action: NButton.ghost(
              label: context.l10n.changeFilters,
              onPressed: () => openPage(context, const FiltersPage()),
            ),
          )
        else
          _Panel([
            for (final s in list)
              _Row(
                tile: NIcon(categoryIcon(s.category), size: 30),
                title: s.title,
                meta: s.mine
                    ? context.l10n.you
                    : '${s.who} · ${context.l10n.km(s.km)}',
                pill: context.l10n.ratingOf(s),
                price: context.l10n.servicePrice(s),
                action: context.l10n.requestAction,
                onAction: s.mine || s.workDays.isEmpty
                    ? null
                    : () => openPage(context, ServiceRequestPage(service: s)),
                onTap: () => openPage(context, ServicePage(service: s)),
              ),
          ]),
      ],
    );
  }

  /// Why there may be nothing in a list that comes from the server.
  Widget? _problem(BuildContext context) {
    Widget state(String message, String action, VoidCallback onPressed) =>
        NEmptyState(
          message: message,
          action: NButton(label: action, onPressed: onPressed),
        );
    if (nearbyStore.failed) {
      return state(
        context.l10n.listNotLoaded,
        context.l10n.tryAgain,
        () => unawaited(refreshFeed()),
      );
    }
    if (nearbyStore.loading) return const NLoading();
    if (store.hasArea) return null;
    return state(
      context.l10n.areaNeededNearby,
      context.l10n.shareArea,
      () => shareArea(context),
    );
  }

  (String, List<Widget>) _help(BuildContext context, int km) {
    final list = store.matchingHelps();
    return (
      context.l10n.openRequestsCount(list.where((h) => !h.resolved).length),
      [
        NChipRow(
          chips: [
            for (final cat in helpCategories)
              NChip(
                label: context.l10n.categoryName(cat),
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
              NMeta(context.l10n.sort),
              NLink(
                store.helpNewestFirst
                    ? context.l10n.newest
                    : context.l10n.nearest,
                onTap: () => store.update(
                  () => store.helpNewestFirst = !store.helpNewestFirst,
                ),
              ),
            ],
          ),
        ),
        if (list.isEmpty)
          _problem(context) ??
              NEmptyState(
                message: context.l10n.noOpenRequestsWithin(km),
                action: NButton(
                  label: context.l10n.askForHelp,
                  onPressed: () => openPage(
                    context,
                    const ComposerPage(type: ComposeType.help),
                  ),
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
      context.l10n.eventsWithin(list.length, km),
      [
        if (list.isEmpty)
          _problem(context) ??
              NEmptyState(
                message: context.l10n.noEventsWithin(km),
                action: NButton(
                  label: context.l10n.createAnEvent,
                  onPressed: () => openPage(
                    context,
                    const ComposerPage(type: ComposeType.event),
                  ),
                ),
              )
        else
          _Panel([for (final e in list) _EventRow(event: e)]),
      ],
    );
  }

  (String, List<Widget>) _people(BuildContext context, int km) {
    final list = store.neighbours();
    return (
      context.l10n.neighboursWithin(list.length, km),
      [
        if (list.isEmpty)
          _problem(context) ??
              NEmptyState(
                message: context.l10n.noNeighboursWithin(km),
                note: context.l10n.noNeighboursNote,
              )
        else
          _Panel([
            for (final p in list)
              _Row(
                tile: _TileText(initialsOf(p.who)),
                title: p.who,
                meta: context.l10n.kmAway(p.km),
                pill: context.l10n.nearbyKind(p),
                price: p.title,
                action: context.l10n.messageAction,
                onAction: () => openPage(context, ChatPage.about(p)),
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
                    context.l10n.searchHint,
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
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            ExcludeSemantics(
              child: SizedBox(
                width: 36,
                height: 52,
                // The line next to it says the same in words.
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.4,
                  child: Center(child: tile),
                ),
              ),
            ),
            Expanded(child: child),
          ],
        ),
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
  final String? pill;
  final String price;
  final String action;
  final VoidCallback? onAction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return _RowFrame(
      tile: tile,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NBeside(
            end: pill == null ? null : NPill(pill!, star: true),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [NName(title), NMeta(meta)],
            ),
          ),
          const SizedBox(height: 10),
          NBeside(
            align: CrossAxisAlignment.center,
            end: onAction == null
                ? null
                : NButton(label: action, small: true, onPressed: onAction),
            child: Text(
              price,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: figtree(
                16,
                w: 700,
                color: context.colors.text,
                tabular: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpRow extends StatelessWidget {
  const _HelpRow({required this.help, required this.onTap});

  final HelpRequest help;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _RowFrame(
      tile: NIcon(categoryIcon(help.category), size: 30),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 6,
              children: [
                NPill(context.l10n.categoryName(help.category)),
                NPill(
                  help.resolved
                      ? context.l10n.statusResolved
                      : context.l10n.statusOpen,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          NName(help.title),
          NMeta(
            [
              if (!help.mine) context.l10n.kmAway(help.km),
              context.l10n.ago(help.at),
              context.l10n.responsesCount(help.responses),
            ].join(' · '),
          ),
        ],
      ),
    );
  }
}

class _EventRow extends StatefulWidget {
  const _EventRow({required this.event});

  final NearbyEvent event;

  @override
  State<_EventRow> createState() => _EventRowState();
}

class _EventRowState extends State<_EventRow> {
  bool _busy = false;

  Future<void> _join() async {
    if (_busy) return;
    _busy = true;
    await changeRsvp(context, widget.event);
    _busy = false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final e = widget.event;
    void open() => openPage<void>(context, EventPage(event: e));
    void waitlist() => openPage<void>(context, WaitlistPage(event: e));
    // Leaving is on the event's page, so that a stray tap costs nobody a place.
    final (action, onAction) = e.mine
        ? (l10n.hosting, open)
        : e.waiting
        ? (l10n.waitlist, waitlist)
        : e.place > 0 || e.cancelled || e.started
        ? (e.place > 0 ? l10n.going : l10n.show, open)
        : e.full
        ? (l10n.waitlist, waitlist)
        : (l10n.rsvp, _join);
    return _Row(
      tile: _DateTile(e.at),
      title: e.title,
      meta: [
        l10n.dayTime(e.at),
        e.area,
        if (!e.mine) l10n.km(e.km),
      ].join(' · '),
      pill: e.cancelled
          ? l10n.orderCancelled
          : e.full
          ? l10n.full
          : l10n.spotsLeft(e.limit - e.going),
      price: l10n.goingOf(e.going, e.limit),
      action: action,
      onAction: onAction,
      onTap: open,
    );
  }
}

/// Weekday above the day of the month.
class _DateTile extends StatelessWidget {
  const _DateTile(this.at);

  final DateTime at;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TileText(context.l10n.weekday(at)),
        Text(
          '${at.day}',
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

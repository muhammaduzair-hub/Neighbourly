import 'package:flutter/material.dart';

import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../messages/presentation/chat_page.dart';
import '../../../core/widgets/page_shell.dart';
import '../../events/presentation/event_page.dart';
import '../data/service_repository.dart';
import '../nearby_store.dart';
import 'help_page.dart';
import 'service_page.dart';

/// Search across services, events, neighbours and help requests.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<(String, String, String, Widget)> _matches(String q) => [
    for (final s in nearbyStore.services.where((s) => s.active))
      (
        context.l10n.service,
        s.title,
        '${context.l10n.categoryName(s.category)} · ${s.who}',
        ServicePage(service: s) as Widget,
      ),
    for (final e in nearbyStore.events)
      (context.l10n.event, e.title, e.area, EventPage(event: e) as Widget),
    for (final p in store.neighbours())
      (context.l10n.neighbour, p.who, p.title, ChatPage.about(p) as Widget),
    for (final h in nearbyStore.help)
      (
        context.l10n.help,
        h.title,
        context.l10n.kmAway(h.km),
        HelpPage(help: h) as Widget,
      ),
  ].where((x) => '${x.$2} ${x.$3}'.toLowerCase().contains(q)).toList();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      gapPadding: 0,
      borderRadius: BorderRadius.circular(99),
      borderSide: BorderSide(color: color, width: width),
    );
    final q = _query.text.trim();
    final found = q.isEmpty ? null : _matches(q.toLowerCase());
    return SubPage(
      title: context.l10n.search,
      children: [
        TextField(
          controller: _query,
          autofocus: true,
          textInputAction: TextInputAction.search,
          style: figtree(15, color: c.text),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: context.l10n.searchHint,
            enabledBorder: border(c.field, 1),
            focusedBorder: border(c.primary, 2),
          ),
        ),
        const SizedBox(height: 12),
        NChipRow(
          chips: [
            for (final t in serviceCategories.take(5).map(l10n.categoryName))
              NChip(label: t, onTap: () => setState(() => _query.text = t)),
          ],
        ),
        if (found == null)
          Padding(
            padding: const EdgeInsets.only(top: 13),
            child: NMeta(context.l10n.searchTip),
          )
        else if (found.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 13),
            child: NMeta(context.l10n.noMatches(q)),
          )
        else
          for (final (kind, title, meta, page) in found)
            NCard(
              onTap: () => openPage(context, page),
              child: Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [NName(title), NMeta(meta)],
                    ),
                  ),
                  NPill(kind),
                ],
              ),
            ),
      ],
    );
  }
}

/// Filters for the services list.
class FiltersPage extends StatelessWidget {
  const FiltersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appListenable,
      builder: (context, _) => SubPage(
        title: context.l10n.filters,
        footer: [
          NButton(
            label: context.l10n.showResults(store.matchingServices().length),
            onPressed: () => Navigator.of(context).pop(),
          ),
          NButton.ghost(
            label: context.l10n.reset,
            onPressed: () => store.update(() {
              store.serviceCats.clear();
              store.servicePrice = 'Any';
              store.ratedOnly = false;
            }),
          ),
        ],
        children: [
          NMeta(context.l10n.services),
          const SizedBox(height: 13),
          NLabel(context.l10n.category),
          NChipRow(
            chips: [
              for (final cat in serviceCategories)
                NChip(
                  label: context.l10n.categoryName(cat),
                  selected: store.serviceCats.contains(cat),
                  onTap: () => store.update(
                    () =>
                        store.serviceCats.remove(cat) ||
                        store.serviceCats.add(cat),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          NLabel(context.l10n.price),
          NSegPick(
            options: const ['Any', 'Fixed price', 'Quote'],
            labelOf: context.l10n.priceOption,
            selected: store.servicePrice,
            onChanged: (v) => store.update(() => store.servicePrice = v),
          ),
          const SizedBox(height: 12),
          NSwitchRow(
            label: context.l10n.ratedFour,
            value: store.ratedOnly,
            onChanged: (v) => store.update(() => store.ratedOnly = v),
          ),
        ],
      ),
    );
  }
}

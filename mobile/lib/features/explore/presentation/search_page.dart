import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../events/presentation/event_page.dart';
import '../../messages/presentation/chat_page.dart';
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
    for (final s in store.services)
      ('Service', s.title, s.area, ServicePage(service: s) as Widget),
    for (final e in store.events)
      ('Event', e.title, e.where, EventPage(event: e) as Widget),
    for (final p in samplePeople)
      (
        'Neighbour',
        p.name,
        p.about,
        ChatPage(chat: store.chat(p.chat)) as Widget,
      ),
    for (final h in store.helps)
      ('Help', h.title, '${kmText(h.km)} km away', HelpPage(help: h) as Widget),
  ].where((x) => '${x.$2} ${x.$3}'.toLowerCase().contains(q)).toList();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      gapPadding: 0,
      borderRadius: BorderRadius.circular(99),
      borderSide: BorderSide(color: color, width: width),
    );
    final q = _query.text.trim();
    final found = q.isEmpty ? null : _matches(q.toLowerCase());
    return SubPage(
      title: 'Search',
      children: [
        TextField(
          controller: _query,
          autofocus: true,
          textInputAction: TextInputAction.search,
          style: figtree(15, color: c.text),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search services, events and people',
            enabledBorder: border(c.field, 1),
            focusedBorder: border(c.primary, 2),
          ),
        ),
        const SizedBox(height: 12),
        NChipRow(
          chips: [
            for (final t in const [
              'Electrician',
              'Tutor',
              'Walking',
              'Dinner',
              'Ladder',
            ])
              NChip(label: t, onTap: () => setState(() => _query.text = t)),
          ],
        ),
        if (found == null)
          const Padding(
            padding: EdgeInsets.only(top: 13),
            child: NMeta(
              'Try a service, an event, a neighbour or a help request.',
            ),
          )
        else if (found.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 13),
            child: NMeta('No matches for “$q”. Try a broader word.'),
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
        title: 'Filters',
        footer: [
          NButton(
            label: 'Show ${store.matchingServices().length} results',
            onPressed: () => Navigator.of(context).pop(),
          ),
          NButton.ghost(
            label: 'Reset',
            onPressed: () => store.update(() {
              store.serviceCats.clear();
              store.servicePrice = 'Any';
              store.ratedOnly = false;
            }),
          ),
        ],
        children: [
          const NMeta('Services'),
          const SizedBox(height: 13),
          const NLabel('Category'),
          NChipRow(
            chips: [
              for (final cat in const [
                'Electrician',
                'Home tutor',
                'Home chef',
                'Plumber',
                'Cleaning',
              ])
                NChip(
                  label: cat,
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
          const NLabel('Price'),
          NSegPick(
            options: const ['Any', 'Fixed price', 'Quote'],
            selected: store.servicePrice,
            onChanged: (v) => store.update(() => store.servicePrice = v),
          ),
          const SizedBox(height: 12),
          NSwitchRow(
            label: 'Rated 4 and above',
            value: store.ratedOnly,
            onChanged: (v) => store.update(() => store.ratedOnly = v),
          ),
        ],
      ),
    );
  }
}

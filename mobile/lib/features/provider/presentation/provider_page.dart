import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../create/presentation/composer_page.dart';
import '../../explore/presentation/service_page.dart';

/// Provider dashboard: own listings and incoming requests.
class ProviderPage extends StatefulWidget {
  const ProviderPage({super.key});

  @override
  State<ProviderPage> createState() => _ProviderPageState();
}

class _ProviderPageState extends State<ProviderPage> {
  int _segment = 0;

  void _compose([MockListing? listing]) => openPage<void>(
    context,
    ComposerPage(type: ComposeType.listing, listing: listing),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final requests = store.requests.length;
        return SubPage(
          title: 'Provider',
          trailing: NButton(
            label: '+ New listing',
            small: true,
            onPressed: _compose,
          ),
          children: [
            NCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NName('${store.name} · Home services'),
                        const NMeta('Covers Maple Park and Riverside Society'),
                      ],
                    ),
                  ),
                  const NPill('4.9 · 38 reviews', star: true),
                ],
              ),
            ),
            ButtonRow([
              NButton.ghost(
                label: 'Availability',
                onPressed: () =>
                    openPage<void>(context, const AvailabilityPage()),
              ),
              NButton.ghost(
                label: 'Public page',
                onPressed: () => openPage<void>(
                  context,
                  ServicePage(service: store.services.first, own: true),
                ),
              ),
            ], gap: 8),
            const SizedBox(height: 12),
            NSegControl(
              options: [
                'Listings',
                requests == 0 ? 'Requests' : 'Requests ($requests)',
              ],
              selected: _segment,
              onChanged: (i) => setState(() => _segment = i),
            ),
            if (_segment == 0)
              for (final l in store.listings)
                _ListingCard(listing: l, onEdit: () => _compose(l))
            else if (requests == 0)
              const NEmptyState(
                message: 'No open requests right now.',
                note:
                    'Listings with clear photos and prices get more requests.',
              )
            else
              for (final r in store.requests) _RequestCard(request: r),
          ],
        );
      },
    );
  }
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.listing, required this.onEdit});

  final MockListing listing;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    return Opacity(
      opacity: l.active ? 1 : .65,
      child: NCard(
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
                    children: [
                      NName(l.title),
                      NMeta('${l.cat} · ${l.price}'),
                      NMeta(l.cover),
                    ],
                  ),
                ),
                NToggle(
                  value: l.active,
                  label: 'Listing active: ${l.title}',
                  onChanged: (v) {
                    store.update(() => l.active = v);
                    toast(
                      context,
                      v
                          ? 'Listing is visible in Explore.'
                          : 'Listing hidden. Existing orders are not affected.',
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              children: [
                for (final t in [
                  '${l.views} views',
                  '${l.requests} request${l.requests == 1 ? '' : 's'}',
                  l.active ? 'Visible in Explore' : 'Hidden from Explore',
                ])
                  Text(t, style: figtree(12, color: context.colors.muted)),
              ],
            ),
            const SizedBox(height: 12),
            ButtonRow([
              NButton.ghost(label: 'Edit', dense: true, onPressed: onEdit),
              NButton.ghost(
                label: 'Duplicate',
                dense: true,
                onPressed: () {
                  store.update(
                    () => store.listings.add(
                      MockListing(
                        title: '${l.title} (copy)',
                        cat: l.cat,
                        price: l.price,
                        cover: l.cover,
                      ),
                    ),
                  );
                  toast(context, 'Copy created as a hidden draft.');
                },
              ),
            ], gap: 8),
          ],
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request});

  final MockRequest request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final c = context.colors;
    return NCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NPersonRow(
            initials: r.initials,
            name: r.who,
            meta: '${r.received} · ${r.area}',
            avatarSize: 34,
          ),
          const SizedBox(height: 10),
          NBody('**${r.service}**'),
          Text(
            'Preferred: ${r.when}',
            style: figtree(13, lh: 21.75 / 13, color: c.muted, tabular: true),
          ),
          const SizedBox(height: 6),
          NBody(r.note),
          const NHint('Exact address is shared after you accept a quote.'),
          const SizedBox(height: 12),
          ButtonRow([
            NButton.ghost(
              label: 'Decline',
              dense: true,
              onPressed: () {
                store.update(() => store.requests.remove(r));
                toast(
                  context,
                  'Request declined. The customer is told politely.',
                );
              },
            ),
            NButton(
              label: 'Send quote',
              dense: true,
              onPressed: () => _quote(context),
            ),
          ], gap: 8),
        ],
      ),
    );
  }

  Future<void> _quote(BuildContext context) async {
    num amount = 0;
    final sent = await showNSheet<num>(
      context,
      title: 'Send a quote',
      builder: (context, setState) => [
        NSheetNote(
          'Quote for ${request.service}. The customer can accept, ask a question or decline.',
        ),
        NField(
          label: 'Fixed price (PKR)',
          hint: 'e.g. 4500',
          keyboardType: TextInputType.number,
          action: TextInputAction.next,
          onChanged: (v) =>
              setState(() => amount = num.tryParse(v.trim()) ?? 0),
        ),
        const NField(
          label: 'What is included (optional)',
          hint: 'e.g. labour, parts up to Rs 1,500',
          maxLength: 160,
          action: TextInputAction.done,
        ),
        NButton(
          label: 'Send quote',
          onPressed: amount > 0
              ? () => Navigator.of(context).pop(amount)
              : null,
        ),
      ],
    );
    if (sent == null) return;
    if (context.mounted) {
      toast(
        context,
        'Quote of ${pkr(sent)} sent. The customer can accept or decline.',
      );
    }
    store.update(() => store.requests.remove(request));
  }
}

/// Days the provider takes bookings.
class AvailabilityPage extends StatelessWidget {
  const AvailabilityPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appListenable,
      builder: (context, _) => SubPage(
        title: 'Availability',
        footer: [
          NButton(
            label: 'Save availability',
            onPressed: () => toast(
              context,
              'Availability saved. Customers see your open days.',
            ),
          ),
        ],
        children: [
          const NMeta('Days you take bookings. Customers only see open days.'),
          const SizedBox(height: 13),
          for (final d in const [
            'Mon',
            'Tue',
            'Wed',
            'Thu',
            'Fri',
            'Sat',
            'Sun',
          ])
            NSwitchRow(
              label: d,
              bold: true,
              vertical: 12,
              detail: (store.flags['avail.$d'] ?? false)
                  ? '09:00–17:00'
                  : 'Closed',
              value: store.flags['avail.$d'] ?? false,
              onChanged: (_) => store.toggle('avail.$d'),
            ),
          const SizedBox(height: 16),
          NFormRow(
            label: 'Coverage',
            child: NBody(
              'Within ${radiusKm.value} km of you. Change in Profile, Discovery radius.',
            ),
          ),
        ],
      ),
    );
  }
}

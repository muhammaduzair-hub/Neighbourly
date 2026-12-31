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
          title: context.l10n.provider,
          trailing: NButton(
            label: context.l10n.newListing,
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
                        NName(context.l10n.homeServices(store.name)),
                        NMeta(
                          context.l10n.coversAreas(
                            'Maple Park',
                            'Riverside Society',
                          ),
                        ),
                      ],
                    ),
                  ),
                  NPill(context.l10n.ratingReviews(38, 4.9), star: true),
                ],
              ),
            ),
            ButtonRow([
              NButton.ghost(
                label: context.l10n.availability,
                onPressed: () =>
                    openPage<void>(context, const AvailabilityPage()),
              ),
              NButton.ghost(
                label: context.l10n.publicPage,
                onPressed: () => openPage<void>(
                  context,
                  ServicePage(service: store.services.first, own: true),
                ),
              ),
            ], gap: 8),
            const SizedBox(height: 12),
            NSegControl(
              options: [
                context.l10n.listings,
                requests == 0
                    ? context.l10n.requests
                    : context.l10n.requestsTitle(requests),
              ],
              selected: _segment,
              onChanged: (i) => setState(() => _segment = i),
            ),
            if (_segment == 0)
              for (final l in store.listings)
                _ListingCard(listing: l, onEdit: () => _compose(l))
            else if (requests == 0)
              NEmptyState(
                message: context.l10n.noOpenRequestsNow,
                note: context.l10n.listingsTip,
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
                      NMeta('${context.l10n.categoryName(l.cat)} · ${l.price}'),
                      NMeta(l.cover),
                    ],
                  ),
                ),
                NToggle(
                  value: l.active,
                  label: context.l10n.listingActive(l.title),
                  onChanged: (v) {
                    store.update(() => l.active = v);
                    toast(
                      context,
                      v
                          ? context.l10n.listingVisible
                          : context.l10n.listingHidden,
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
                  context.l10n.viewsCount(l.views),
                  context.l10n.requestsCount(l.requests),
                  l.active
                      ? context.l10n.visibleInExplore
                      : context.l10n.hiddenFromExplore,
                ])
                  Text(t, style: figtree(12, color: context.colors.muted)),
              ],
            ),
            const SizedBox(height: 12),
            ButtonRow([
              NButton.ghost(
                label: context.l10n.edit,
                dense: true,
                onPressed: onEdit,
              ),
              NButton.ghost(
                label: context.l10n.duplicate,
                dense: true,
                onPressed: () {
                  store.update(
                    () => store.listings.add(
                      MockListing(
                        title: context.l10n.copyOf(l.title),
                        cat: l.cat,
                        price: l.price,
                        cover: l.cover,
                      ),
                    ),
                  );
                  toast(context, context.l10n.copyCreated);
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
            context.l10n.preferred(r.when),
            style: figtree(13, lh: 21.75 / 13, color: c.muted, tabular: true),
          ),
          const SizedBox(height: 6),
          NBody(r.note),
          NHint(context.l10n.addressAfterQuote),
          const SizedBox(height: 12),
          ButtonRow([
            NButton.ghost(
              label: context.l10n.decline,
              dense: true,
              onPressed: () {
                store.update(() => store.requests.remove(r));
                toast(context, context.l10n.requestDeclined);
              },
            ),
            NButton(
              label: context.l10n.sendQuote,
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
      title: context.l10n.sendAQuote,
      builder: (context, setState) => [
        NSheetNote(context.l10n.quoteFor(request.service)),
        NField(
          label: context.l10n.fixedPricePkr,
          hint: context.l10n.quoteHint,
          keyboardType: TextInputType.number,
          action: TextInputAction.next,
          onChanged: (v) =>
              setState(() => amount = num.tryParse(v.trim()) ?? 0),
        ),
        NField(
          label: context.l10n.includedOptional,
          hint: context.l10n.includedHint(context.l10n.pkr(1500)),
          maxLength: 160,
          action: TextInputAction.done,
        ),
        NButton(
          label: context.l10n.sendQuote,
          onPressed: amount > 0
              ? () => Navigator.of(context).pop(amount)
              : null,
        ),
      ],
    );
    if (sent == null) return;
    if (context.mounted) {
      toast(context, context.l10n.quoteSent(context.l10n.pkr(sent)));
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
        title: context.l10n.availability,
        footer: [
          NButton(
            label: context.l10n.saveAvailability,
            onPressed: () => toast(context, context.l10n.availabilitySaved),
          ),
        ],
        children: [
          NMeta(context.l10n.availabilityLead),
          const SizedBox(height: 13),
          for (final (i, d) in const [
            'Mon',
            'Tue',
            'Wed',
            'Thu',
            'Fri',
            'Sat',
            'Sun',
          ].indexed)
            NSwitchRow(
              // 1 January 2024 was a Monday.
              label: context.l10n.weekday(DateTime(2024, 1, 1 + i)),
              bold: true,
              vertical: 12,
              detail: (store.flags['avail.$d'] ?? false)
                  ? '09:00–17:00'
                  : context.l10n.closed,
              value: store.flags['avail.$d'] ?? false,
              onChanged: (_) => store.toggle('avail.$d'),
            ),
          const SizedBox(height: 16),
          NFormRow(
            label: context.l10n.coverage,
            child: NBody(context.l10n.coverageNote(radiusKm.value)),
          ),
        ],
      ),
    );
  }
}

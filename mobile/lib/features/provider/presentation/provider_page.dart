import 'package:flutter/material.dart';

import '../../../core/data/failure.dart';
import '../../../core/state/app_state.dart';
import '../../../core/state/session.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../create/presentation/composer_page.dart';
import '../../explore/data/service_repository.dart';
import '../../explore/nearby_store.dart';
import '../../explore/presentation/service_page.dart';
import '../../orders/order_store.dart';
import '../../orders/presentation/orders_page.dart';

/// Provider dashboard: own services and the orders they got.
class ProviderPage extends StatefulWidget {
  const ProviderPage({super.key, this.orders = false});

  /// Opens on the orders.
  final bool orders;

  @override
  State<ProviderPage> createState() => _ProviderPageState();
}

class _ProviderPageState extends State<ProviderPage> {
  late int _segment = widget.orders ? 1 : 0;
  bool _busy = false;

  void _compose([Service? service]) => openPage<void>(
    context,
    ComposerPage(type: ComposeType.listing, service: service),
  );

  /// Makes a change, shows the new state and says how it went.
  Future<void> _do(Future<void> Function() change, String done) async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    var said = done;
    try {
      await change();
      await reload(nearbyStore.syncServices);
    } on Failure catch (f) {
      said = l10n.failure(f);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    toast(context, said);
  }

  Future<void> _delete(Service s) async {
    final l10n = context.l10n;
    final yes = await confirmSheet(
      context,
      title: l10n.deleteServiceQuestion(s.title),
      note: l10n.deleteServiceNote,
      confirm: l10n.deleteService,
      cancel: l10n.cancel,
    );
    if (yes) await _do(() => serviceData.delete(s.id), l10n.serviceDeleted);
  }

  /// A hidden copy without the photos, to change and show later.
  Future<void> _copy(Service s) {
    final title = context.l10n.copyOf(s.title);
    return _do(
      () => serviceData.save(
        title: title.runes.length > 80 ? s.title : title,
        category: s.category,
        text: s.text,
        price: s.price,
        radiusKm: s.radiusKm,
        active: false,
      ),
      context.l10n.copyCreated,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([store, nearbyStore, orderStore]),
      builder: (context, _) {
        final l10n = context.l10n;
        final services = nearbyStore.myServices;
        final open = orderStore.openCount(selling: true);
        final rating = services.isEmpty ? null : l10n.ratingOf(services.first);
        return SubPage(
          title: l10n.provider,
          trailing: NButton(
            label: l10n.newListing,
            small: true,
            onPressed: _compose,
          ),
          children: [
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NBeside(
                    align: CrossAxisAlignment.center,
                    end: rating == null ? null : NPill(rating, star: true),
                    child: NName(store.shownName),
                  ),
                  if (store.hood.isNotEmpty) NMeta(store.hood),
                  NMeta(
                    store.workDays.isEmpty
                        ? l10n.noBookings
                        : l10n.worksOn(l10n.dayNames(store.workDays)),
                  ),
                ],
              ),
            ),
            NButton.ghost(
              label: l10n.availability,
              onPressed: () =>
                  openPage<void>(context, const AvailabilityPage()),
            ),
            const SizedBox(height: 12),
            NSegControl(
              options: [
                l10n.listings,
                open == 0
                    ? l10n.ordersSelling
                    : l10n.withCount(l10n.ordersSelling, open),
              ],
              selected: _segment,
              onChanged: (i) => setState(() => _segment = i),
            ),
            if (_segment == 1)
              ...orderList(
                context,
                selling: true,
                empty: NEmptyState(
                  message: l10n.noOpenRequestsNow,
                  note: l10n.listingsTip,
                ),
              )
            else if (services.isEmpty)
              NEmptyState(
                message: nearbyStore.failed
                    ? l10n.listNotLoaded
                    : l10n.noServicesYet,
                note: nearbyStore.failed ? null : l10n.noServicesYetNote,
              )
            else
              for (final s in services) _card(s),
          ],
        );
      },
    );
  }

  Widget _card(Service s) {
    final l10n = context.l10n;
    // A hidden one is not faded: its text would be too hard to read.
    return NCard(
      onTap: () => openPage<void>(context, ServicePage(service: s)),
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
                    NName(s.title),
                    NMeta(
                      [
                        l10n.categoryName(s.category),
                        l10n.servicePrice(s),
                        l10n.km(s.radiusKm),
                      ].join(' · '),
                    ),
                  ],
                ),
              ),
              NToggle(
                value: s.active,
                label: l10n.listingActive(s.title),
                onChanged: _busy
                    ? null
                    : (on) => _do(
                        () => serviceData.setActive(s.id, on: on),
                        on ? l10n.listingVisible : l10n.listingHidden,
                      ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            children: [
              for (final t in [
                l10n.requestsCount(s.requests),
                s.active ? l10n.visibleInExplore : l10n.hiddenFromExplore,
              ])
                Text(t, style: figtree(12, color: context.colors.muted)),
            ],
          ),
          const SizedBox(height: 12),
          EvenRow([
            NButton.ghost(
              label: l10n.edit,
              dense: true,
              onPressed: () => _compose(s),
            ),
            NButton.ghost(
              label: l10n.duplicate,
              dense: true,
              onPressed: _busy ? null : () => _copy(s),
            ),
            NButton.ghost(
              label: l10n.delete,
              dense: true,
              onPressed: _busy ? null : () => _delete(s),
            ),
          ], gap: 8),
        ],
      ),
    );
  }
}

/// Days the provider takes bookings.
class AvailabilityPage extends StatefulWidget {
  const AvailabilityPage({super.key});

  @override
  State<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends State<AvailabilityPage> {
  late final _days = {...store.workDays};
  bool _busy = false;

  Future<void> _save() async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    var said = l10n.availabilitySaved;
    try {
      await saveWorkDays({..._days});
      await reload(nearbyStore.syncServices);
    } on Failure catch (f) {
      said = l10n.failure(f);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    toast(context, said);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SubPage(
      title: l10n.availability,
      footer: [
        NButton(
          label: l10n.saveAvailability,
          busy: _busy,
          // Saving days that were never loaded would erase the real ones.
          onPressed: store.profileLoaded ? _save : null,
        ),
      ],
      children: [
        NMeta(l10n.availabilityLead),
        const SizedBox(height: 13),
        for (var d = 1; d <= 7; d++)
          NSwitchRow(
            label: l10n.dayNames({d}),
            bold: true,
            vertical: 12,
            detail: _days.contains(d) ? l10n.openDay : l10n.closed,
            value: _days.contains(d),
            onChanged: (on) =>
                setState(() => on ? _days.add(d) : _days.remove(d)),
          ),
        const SizedBox(height: 16),
        NFormRow(label: l10n.coverage, child: NBody(l10n.coverageNote)),
      ],
    );
  }
}

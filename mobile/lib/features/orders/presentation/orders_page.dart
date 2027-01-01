import 'package:flutter/material.dart';

import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../data/order_repository.dart';
import '../order_store.dart';
import 'order_page.dart';

/// Services I requested.
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: orderStore,
    builder: (context, _) => SubPage(
      title: context.l10n.myOrders,
      children: [
        ...orderList(
          context,
          selling: false,
          empty: NEmptyState(
            message: context.l10n.noOrdersYet,
            note: context.l10n.noOrdersYetNote,
            action: NButton(
              label: context.l10n.findServices,
              onPressed: () {
                exploreSegment.value = 0;
                homeTab.value = 1;
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
            ),
          ),
        ),
      ],
    ),
  );
}

/// Open orders, then closed ones. For the ones I made or the ones I got.
List<Widget> orderList(
  BuildContext context, {
  required bool selling,
  required Widget empty,
}) {
  final l10n = context.l10n;
  final list = orderStore.list(selling: selling);
  if (list.isEmpty) {
    return [
      if (orderStore.failed)
        NEmptyState(
          message: l10n.listNotLoaded,
          action: NButton(label: l10n.tryAgain, onPressed: orderStore.load),
        )
      else if (!orderStore.loaded)
        const NLoading()
      else
        empty,
    ];
  }
  return [
    for (final (title, open) in [
      (l10n.openOrdersTitle, true),
      (l10n.closedOrdersTitle, false),
    ])
      if (list.any((o) => o.status.open == open)) ...[
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 8),
          child: NName(title),
        ),
        for (final o in list)
          if (o.status.open == open) _OrderCard(order: o),
      ],
  ];
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final ServiceOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final o = order;
    return NCard(
      onTap: () => openPage<void>(context, OrderPage(id: o.id)),
      child: NBeside(
        end: NPill(l10n.orderStatus(o.status)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NName(o.title),
            NMeta(
              [
                o.other,
                o.scheduledAt == null
                    ? '${l10n.dayText(o.day)}, ${l10n.dayPart(o.part)}'
                    : l10n.dayTime(o.scheduledAt!),
                if (o.amount != null) l10n.pkr(o.amount!),
              ].join(' · '),
            ),
          ],
        ),
      ),
    );
  }
}

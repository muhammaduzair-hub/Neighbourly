import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../explore/presentation/service_page.dart';
import '../../messages/presentation/chat_page.dart';
import 'review_page.dart';

/// Service order: what was asked, where it stands, and the valid next steps.
class OrderPage extends StatelessWidget {
  const OrderPage({super.key});

  static const _flow = [
    OrderStatus.requested,
    OrderStatus.quoted,
    OrderStatus.accepted,
    OrderStatus.scheduled,
    OrderStatus.inProgress,
    OrderStatus.completed,
    OrderStatus.reviewed,
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final o = store.order;
        final (note, warn) = _note(o);
        final actions = _actions(context, o);
        return SubPage(
          title: o.title,
          titleSize: 20,
          trailing: NPill(
            o.status.label,
            fill: o.status.ended ? const Color(0xFFFEE4E2) : null,
            color: o.status.ended ? _red : null,
          ),
          children: [
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NName(o.who),
                  NMeta(o.meta),
                  const SizedBox(height: 12),
                  NBody(o.desc),
                ],
              ),
            ),
            NAlert(note, warn: warn),
            NCard(child: _Stepper(order: o)),
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: ButtonRow(actions),
              ),
            const SizedBox(height: 12),
            const NMeta(
              'Status changes are recorded with time and who made them.',
              align: TextAlign.center,
            ),
          ],
        );
      },
    );
  }

  static const _red = Color(0xFFB42318);

  (String, bool) _note(MockOrder o) => switch (o.status) {
    OrderStatus.requested => (
      'Request sent. Waiting for the provider to send a quote.',
      false,
    ),
    OrderStatus.quoted => (
      'Quote: **${pkr(o.amount)} fixed**, parts up to Rs 1,500. Valid 7 days. Review before you accept.',
      false,
    ),
    OrderStatus.accepted => (
      'You accepted the quote. Pick a date that suits you.',
      false,
    ),
    OrderStatus.scheduled => (
      'Booked for ${o.when}. You can cancel free of charge until 24 h before.',
      false,
    ),
    OrderStatus.inProgress => (
      'The provider is on site. Chat stays open for updates.',
      false,
    ),
    OrderStatus.completed => (
      'Work done. Confirm completion within 48 h or it confirms automatically.',
      true,
    ),
    OrderStatus.reviewed => (
      'Thanks for reviewing. Your feedback helps neighbours choose well.',
      false,
    ),
    OrderStatus.declined => (
      'You declined this quote. The provider has been told. You can request again.'
          '${o.declineReason.isEmpty ? '' : ' Your reason: “${o.declineReason}”.'}',
      true,
    ),
    OrderStatus.cancelled => ('Order closed.', true),
  };

  List<Widget> _actions(BuildContext context, MockOrder o) {
    void move(OrderStatus next, String message) {
      store.setOrder(next);
      toast(context, message);
    }

    return switch (o.status) {
      OrderStatus.requested => [
        NButton.danger(
          label: 'Cancel request',
          onPressed: () => _cancel(context),
        ),
      ],
      OrderStatus.quoted => [
        NButton(label: 'Review quote', onPressed: () => _quote(context)),
        NButton.ghost(
          label: 'Message',
          onPressed: () =>
              openPage<void>(context, ChatPage(chat: store.chat('elec'))),
        ),
      ],
      OrderStatus.accepted => [
        NButton(label: 'Pick a date', onPressed: () => _schedule(context)),
        NButton.danger(label: 'Cancel', onPressed: () => _cancel(context)),
      ],
      OrderStatus.scheduled => [
        NButton(
          label: 'Provider started work',
          onPressed: () => move(
            OrderStatus.inProgress,
            'Work started. The provider will confirm when done.',
          ),
        ),
        NButton.ghost(
          label: 'Cancel booking',
          onPressed: () => _cancel(context),
        ),
      ],
      OrderStatus.inProgress => [
        NButton(
          label: 'Confirm completed',
          onPressed: () => move(
            OrderStatus.completed,
            'Thanks for confirming. Leave a review when you like.',
          ),
        ),
      ],
      OrderStatus.completed => [
        NButton(
          label: 'Leave a review',
          onPressed: () => openPage<void>(context, const ReviewPage()),
        ),
      ],
      OrderStatus.declined => [
        NButton.ghost(
          label: 'Request again',
          onPressed: () {
            o.declineReason = '';
            move(
              OrderStatus.requested,
              'New request sent. The provider will re-quote.',
            );
          },
        ),
      ],
      OrderStatus.reviewed || OrderStatus.cancelled => const [],
    };
  }

  Future<void> _quote(BuildContext context) async {
    final amount = pkr(store.order.amount);
    final accept = await showNSheet<bool>(
      context,
      title: 'Quotation',
      builder: (context, _) => [
        Text(amount, style: figtree(28, w: 700, color: context.colors.text)),
        const SizedBox(height: 4),
        const NMeta(
          'Fixed price · includes diagnosis, labour and parts up to Rs 1,500 · valid 7 days',
        ),
        const SizedBox(height: 12),
        NButton(
          label: 'Accept $amount',
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 8),
        NButton.ghost(
          label: 'Decline',
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
    if (accept == null || !context.mounted) return;
    if (accept) {
      store.setOrder(OrderStatus.accepted);
      toast(context, 'Quote accepted. Next: pick a date.');
    } else {
      await _decline(context);
    }
  }

  Future<void> _decline(BuildContext context) async {
    var reason = '';
    final yes = await showNSheet<bool>(
      context,
      title: 'Decline this quote?',
      builder: (context, _) => [
        const NSheetNote('The provider is told. You can request again later.'),
        NField(
          label: 'Reason (optional)',
          hint: 'e.g. the price is higher than I expected',
          maxLength: 200,
          multiline: true,
          onChanged: (v) => reason = v.trim(),
        ),
        NButton.danger(
          label: 'Decline quote',
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 10),
        NButton.ghost(
          label: 'Keep quote',
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
    if (yes != true) return;
    store.order.declineReason = reason;
    store.setOrder(OrderStatus.declined);
    if (context.mounted) toast(context, 'Quote declined. Provider notified.');
  }

  Future<void> _schedule(BuildContext context) async {
    DateTime? day;
    String? time;
    final label = await showNSheet<String>(
      context,
      title: 'Pick a date',
      builder: (context, setState) => [
        NFormRow(
          label: 'Date',
          child: NPickField(
            value: day == null ? null : dayText(day!),
            placeholder: 'dd/mm/yyyy',
            icon: NIcons.cal,
            onTap: () async {
              final d = await pickDay(context, initial: day);
              if (d != null) setState(() => day = d);
            },
          ),
        ),
        const NLabel('Time'),
        NChipRow(
          chips: [
            for (final t in const ['08:00', '10:00', '13:00', '16:00'])
              NChip(
                label: t,
                selected: t == time,
                onTap: () => setState(() => time = t),
              ),
          ],
        ),
        const SizedBox(height: 14),
        NButton(
          label: 'Confirm booking',
          onPressed: day == null || time == null
              ? null
              : () => Navigator.of(context).pop('${dayText(day!)} $time'),
        ),
      ],
    );
    if (label == null) return;
    store.order.when = label;
    store.setOrder(OrderStatus.scheduled);
    if (context.mounted) {
      toast(context, 'Booked for $label. Provider notified.');
    }
  }

  Future<void> _cancel(BuildContext context) async {
    final o = store.order;
    final booked = o.status == OrderStatus.scheduled;
    final yes = await confirmSheet(
      context,
      title: booked ? 'Cancel booking for ${o.when}?' : 'Cancel this request?',
      note: booked
          ? 'Free of charge until 24 h before the booking. Later cancellations may carry a fee set by the provider.'
          : 'The provider is told. No money is taken.',
      confirm: booked ? 'Cancel booking' : 'Cancel request',
      cancel: booked ? 'Keep booking' : 'Keep request',
    );
    if (!yes) return;
    store.setOrder(OrderStatus.cancelled);
    if (context.mounted) {
      toast(context, '${booked ? 'Booking' : 'Request'} cancelled. No charge.');
    }
  }
}

enum _Mark { done, current, todo, ended }

class _Stepper extends StatelessWidget {
  const _Stepper({required this.order});

  final MockOrder order;

  @override
  Widget build(BuildContext context) {
    final status = order.status;
    final at = OrderPage._flow.indexOf(status);
    final finished = status == OrderStatus.reviewed;
    final steps = [
      for (final (i, s) in OrderPage._flow.indexed)
        (
          s.label,
          switch (i) {
            0 => 'Tue 15:58 · You',
            1 when at >= 1 || status.ended =>
              'Tue 16:40 · ${pkr(order.amount)} fixed',
            _ => i == at && !finished ? 'Now' : null,
          },
          status.ended
              ? (i == 0 ? _Mark.done : _Mark.todo)
              : finished || i < at
              ? _Mark.done
              : i == at
              ? _Mark.current
              : _Mark.todo,
        ),
      if (status.ended)
        (status.label, 'Closed. No payment taken.', _Mark.ended),
    ];
    return Column(
      children: [
        for (final (i, (label, note, mark)) in steps.indexed)
          _Step(
            label: label,
            note: note,
            mark: mark,
            last: i == steps.length - 1,
          ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.label,
    required this.note,
    required this.mark,
    required this.last,
  });

  final String label;
  final String? note;
  final _Mark mark;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (fill, rim) = switch (mark) {
      _Mark.done => (c.primary, c.primary),
      _Mark.current => (c.solid, c.primary),
      _Mark.todo => (c.solid, c.line),
      _Mark.ended => (OrderPage._red, OrderPage._red),
    };
    return Stack(
      children: [
        if (!last)
          Positioned(
            left: 11,
            top: 24,
            bottom: 0,
            width: 2,
            child: ColoredBox(color: mark == _Mark.done ? c.primary : c.line),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: last ? 0 : 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: fill,
                  shape: BoxShape.circle,
                  border: Border.all(color: rim, width: 2),
                  boxShadow: [
                    if (mark == _Mark.current)
                      BoxShadow(color: c.primarySoft, spreadRadius: 4),
                  ],
                ),
                child: switch (mark) {
                  _Mark.done => Center(
                    child: NIcon(NIcons.check, size: 15.6, color: c.onPrimary),
                  ),
                  _Mark.ended => const Center(
                    child: NIcon(NIcons.x, size: 15.6, color: Colors.white),
                  ),
                  _ => null,
                },
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      label,
                      style: figtree(
                        15,
                        w: mark == _Mark.todo ? 500 : 600,
                        color: mark == _Mark.todo ? c.muted : c.text,
                      ),
                    ),
                    if (note != null)
                      Text(note!, style: figtree(13, color: c.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

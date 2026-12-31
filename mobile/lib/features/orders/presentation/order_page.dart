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
        final (note, warn) = _note(context, o);
        final actions = _actions(context, o);
        return SubPage(
          title: o.title,
          titleSize: 20,
          trailing: NPill(
            context.l10n.orderStatus(o.status),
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
            NMeta(context.l10n.statusRecorded, align: TextAlign.center),
          ],
        );
      },
    );
  }

  static const _red = Color(0xFFB42318);

  (String, bool) _note(BuildContext context, MockOrder o) => switch (o.status) {
    OrderStatus.requested => (context.l10n.orderRequestedNote, false),
    OrderStatus.quoted => (
      context.l10n.orderQuotedNote(
        context.l10n.pkr(o.amount),
        context.l10n.pkr(1500),
      ),
      false,
    ),
    OrderStatus.accepted => (context.l10n.orderAcceptedNote, false),
    OrderStatus.scheduled => (context.l10n.orderScheduledNote(o.when), false),
    OrderStatus.inProgress => (context.l10n.orderInProgressNote, false),
    OrderStatus.completed => (context.l10n.orderCompletedNote, true),
    OrderStatus.reviewed => (context.l10n.orderReviewedNote, false),
    OrderStatus.declined => (
      o.declineReason.isEmpty
          ? context.l10n.orderDeclinedNote
          : context.l10n.orderDeclinedReasonNote(o.declineReason),
      true,
    ),
    OrderStatus.cancelled => (context.l10n.orderClosed, true),
  };

  List<Widget> _actions(BuildContext context, MockOrder o) {
    void move(OrderStatus next, String message) {
      store.setOrder(next);
      toast(context, message);
    }

    return switch (o.status) {
      OrderStatus.requested => [
        NButton.danger(
          label: context.l10n.cancelRequest,
          onPressed: () => _cancel(context),
        ),
      ],
      OrderStatus.quoted => [
        NButton(
          label: context.l10n.reviewQuote,
          onPressed: () => _quote(context),
        ),
        NButton.ghost(
          label: context.l10n.messageAction,
          onPressed: () =>
              openPage<void>(context, ChatPage(chat: store.chat('elec'))),
        ),
      ],
      OrderStatus.accepted => [
        NButton(
          label: context.l10n.pickDate,
          onPressed: () => _schedule(context),
        ),
        NButton.danger(
          label: context.l10n.cancel,
          onPressed: () => _cancel(context),
        ),
      ],
      OrderStatus.scheduled => [
        NButton(
          label: context.l10n.providerStarted,
          onPressed: () =>
              move(OrderStatus.inProgress, context.l10n.workStarted),
        ),
        NButton.ghost(
          label: context.l10n.cancelBooking,
          onPressed: () => _cancel(context),
        ),
      ],
      OrderStatus.inProgress => [
        NButton(
          label: context.l10n.confirmCompleted,
          onPressed: () =>
              move(OrderStatus.completed, context.l10n.thanksConfirming),
        ),
      ],
      OrderStatus.completed => [
        NButton(
          label: context.l10n.leaveReview,
          onPressed: () => openPage<void>(context, const ReviewPage()),
        ),
      ],
      OrderStatus.declined => [
        NButton.ghost(
          label: context.l10n.requestAgain,
          onPressed: () {
            o.declineReason = '';
            move(OrderStatus.requested, context.l10n.newRequestSent);
          },
        ),
      ],
      OrderStatus.reviewed || OrderStatus.cancelled => const [],
    };
  }

  Future<void> _quote(BuildContext context) async {
    final amount = context.l10n.pkr(store.order.amount);
    final accept = await showNSheet<bool>(
      context,
      title: context.l10n.quotation,
      builder: (context, _) => [
        Text(amount, style: figtree(28, w: 700, color: context.colors.text)),
        const SizedBox(height: 4),
        NMeta(context.l10n.quotationTerms(context.l10n.pkr(1500))),
        const SizedBox(height: 12),
        NButton(
          label: context.l10n.acceptAmount(amount),
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 8),
        NButton.ghost(
          label: context.l10n.decline,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
    if (accept == null || !context.mounted) return;
    if (accept) {
      store.setOrder(OrderStatus.accepted);
      toast(context, context.l10n.quoteAccepted);
    } else {
      await _decline(context);
    }
  }

  Future<void> _decline(BuildContext context) async {
    var reason = '';
    final yes = await showNSheet<bool>(
      context,
      title: context.l10n.declineQuoteQuestion,
      builder: (context, _) => [
        NSheetNote(context.l10n.declineQuoteNote),
        NField(
          label: context.l10n.reasonOptional,
          hint: context.l10n.reasonHint,
          maxLength: 200,
          multiline: true,
          onChanged: (v) => reason = v.trim(),
        ),
        NButton.danger(
          label: context.l10n.declineQuote,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 10),
        NButton.ghost(
          label: context.l10n.keepQuote,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
    if (yes != true) return;
    store.order.declineReason = reason;
    store.setOrder(OrderStatus.declined);
    if (context.mounted) toast(context, context.l10n.quoteDeclined);
  }

  Future<void> _schedule(BuildContext context) async {
    DateTime? day;
    String? time;
    final label = await showNSheet<String>(
      context,
      title: context.l10n.pickDate,
      builder: (context, setState) => [
        NFormRow(
          label: context.l10n.date,
          child: NPickField(
            value: day == null ? null : context.l10n.dayText(day!),
            placeholder: context.l10n.datePlaceholder,
            icon: NIcons.cal,
            onTap: () async {
              final d = await pickDay(context, initial: day);
              if (d != null) setState(() => day = d);
            },
          ),
        ),
        NLabel(context.l10n.time),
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
          label: context.l10n.confirmBooking,
          onPressed: day == null || time == null
              ? null
              : () =>
                    Navigator.of(context)
                        .pop('${context.l10n.dayText(day!)} $time'),
        ),
      ],
    );
    if (label == null) return;
    store.order.when = label;
    store.setOrder(OrderStatus.scheduled);
    if (context.mounted) {
      toast(context, context.l10n.bookedToast(label));
    }
  }

  Future<void> _cancel(BuildContext context) async {
    final o = store.order;
    final booked = o.status == OrderStatus.scheduled;
    final yes = await confirmSheet(
      context,
      title: booked
          ? context.l10n.cancelBookingQuestion(o.when)
          : context.l10n.cancelRequestQuestion,
      note: booked
          ? context.l10n.cancelBookingNote
          : context.l10n.cancelRequestNote,
      confirm: booked ? context.l10n.cancelBooking : context.l10n.cancelRequest,
      cancel: booked ? context.l10n.keepBooking : context.l10n.keepRequest,
    );
    if (!yes) return;
    store.setOrder(OrderStatus.cancelled);
    if (context.mounted) {
      toast(
        context,
        booked ? context.l10n.bookingCancelled : context.l10n.requestCancelled,
      );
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
          context.l10n.orderStatus(s),
          switch (i) {
            0 => 'Tue 15:58 · ${context.l10n.you}',
            1 when at >= 1 || status.ended =>
              'Tue 16:40 · ${context.l10n.amountFixed(context.l10n.pkr(order.amount))}',
            _ => i == at && !finished ? context.l10n.nowLabel : null,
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
        (
          context.l10n.orderStatus(status),
          context.l10n.closedNoPayment,
          _Mark.ended,
        ),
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

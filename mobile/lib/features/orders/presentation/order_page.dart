import 'package:flutter/material.dart';

import '../../../core/data/text.dart';
import '../../../core/data/failure.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../explore/nearby_store.dart';
import '../../explore/presentation/service_page.dart';
import '../../messages/data/chat_repository.dart';
import '../../messages/presentation/chat_page.dart';
import '../data/order_repository.dart';
import '../order_store.dart';
import 'review_page.dart';

const _red = Color(0xFFB42318);

/// Service order: what was asked, where it stands, and what this side can do
/// next.
class OrderPage extends StatefulWidget {
  const OrderPage({super.key, required this.id});

  final String id;

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  bool _busy = false;

  String _first(ServiceOrder o) => o.other.split(' ').first;

  /// Makes a step, shows the new state and says how it went.
  Future<void> _act(
    OrderAction action,
    String done, {
    int? amount,
    String? text,
    DateTime? at,
  }) async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    var said = done;
    try {
      await orderData.act(
        widget.id,
        action,
        amount: amount,
        text: text,
        at: at,
      );
    } on Failure catch (f) {
      said = l10n.failure(f);
    }
    // Also after a failure: the other side may have been faster.
    await orderStore.load();
    if (!mounted) return;
    setState(() => _busy = false);
    toast(context, said);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([orderStore, nearbyStore]),
      builder: (context, _) {
        final l10n = context.l10n;
        final o = orderStore.byId(widget.id);
        if (o == null) {
          return SubPage(
            title: l10n.orderSection,
            children: [NAlert(l10n.noLongerThere, warn: true)],
          );
        }
        final (note, warn) = _note(o);
        final actions = _actions(o);
        return SubPage(
          title: o.title,
          titleSize: 20,
          trailing: NPill(
            l10n.orderStatus(o.status),
            fill: o.status.ended ? const Color(0xFFFEE4E2) : null,
            color: o.status.ended ? _red : null,
          ),
          children: [
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NPersonRow(
                    initials: initialsOf(o.other),
                    name: o.other,
                    photo: o.otherAvatar,
                    meta: o.otherArea,
                    avatarSize: 34,
                    trailing: NButton.ghost(
                      label: l10n.messageAction,
                      small: true,
                      onPressed: () => openPage<void>(
                        context,
                        ChatPage(
                          personId: o.otherId,
                          name: o.other,
                          avatar: o.otherAvatar,
                          about: ChatAbout('order', o.id, o.title),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  NMeta(
                    l10n.preferred(
                      '${l10n.dayText(o.day)}, ${l10n.dayPart(o.part)}',
                    ),
                  ),
                  if (o.note != null) ...[
                    const SizedBox(height: 8),
                    NBody(o.note!, plain: true),
                  ],
                  if (o.included != null) ...[
                    const SizedBox(height: 8),
                    NBody(l10n.orderIncluded(o.included!), plain: true),
                  ],
                ],
              ),
            ),
            NAlert(note, warn: warn),
            for (final row in actions)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: EvenRow(row),
              ),
            if (actions.isNotEmpty) const SizedBox(height: 16),
            if (o.review != null)
              NCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      spacing: 10,
                      children: [
                        Flexible(
                          child: NName(
                            o.selling
                                ? l10n.reviewFrom(_first(o))
                                : l10n.yourReview,
                          ),
                        ),
                        NStars(o.stars!),
                      ],
                    ),
                    const SizedBox(height: 6),
                    NBody(o.review!, plain: true),
                    const SizedBox(height: 6),
                    if (o.reply != null)
                      NComment(who: l10n.providerReply, text: o.reply!)
                    else if (o.selling)
                      NLink(
                        l10n.reply,
                        onTap: () => showReplySheet(context, o.id),
                      ),
                  ],
                ),
              ),
            NCard(child: _Stepper(order: o)),
            NMeta(l10n.statusRecorded, align: TextAlign.center),
          ],
        );
      },
    );
  }

  /// What is going on, and whether it is bad news.
  (String, bool) _note(ServiceOrder o) {
    final l10n = context.l10n;
    final who = _first(o);
    final amount = o.amount == null ? '' : l10n.pkr(o.amount!);
    final when = o.scheduledAt == null ? '' : l10n.dayTime(o.scheduledAt!);
    if (o.status.ended) {
      final mine = o.steps.last.mine;
      final what = o.status == OrderStatus.declined
          ? (mine ? l10n.orderDeclinedYou : l10n.orderDeclinedThem(who))
          : (mine ? l10n.orderCancelledYou : l10n.orderCancelledThem(who));
      return (
        [what, if (o.reason != null) l10n.orderReason(o.reason!)].join(' '),
        true,
      );
    }
    if (o.quoteOver) {
      return (
        o.selling ? l10n.orderQuoteOverSelling : l10n.orderQuoteOver,
        true,
      );
    }
    final text = switch (o.status) {
      OrderStatus.requested when o.selling =>
        o.amount == null
            ? l10n.orderRequestedSelling(who)
            : l10n.orderFixedSelling(who, amount),
      OrderStatus.requested => l10n.orderRequestedNote(who),
      OrderStatus.quoted when o.selling => l10n.orderQuotedSelling(amount, who),
      OrderStatus.quoted => l10n.orderQuotedNote(
        amount,
        l10n.dayText(o.quoteUntil!),
      ),
      OrderStatus.accepted when o.selling => l10n.orderAcceptedSelling(
        amount,
        who,
      ),
      OrderStatus.accepted => l10n.orderAcceptedNote(amount),
      OrderStatus.scheduled when o.selling => l10n.orderScheduledSelling(when),
      OrderStatus.scheduled => l10n.orderScheduledNote(when),
      OrderStatus.inProgress when o.selling => l10n.orderInProgressSelling,
      OrderStatus.inProgress => l10n.orderInProgressNote,
      OrderStatus.completed when o.selling => l10n.orderCompletedSelling(who),
      OrderStatus.completed => l10n.orderCompletedNote(who),
      _ => o.selling ? l10n.orderReviewedSelling(who) : l10n.orderReviewedNote,
    };
    return (text, false);
  }

  /// Rows of one or two buttons.
  List<List<Widget>> _actions(ServiceOrder o) {
    final l10n = context.l10n;
    final status = o.status;
    NButton main(String label, VoidCallback onPressed) =>
        NButton(label: label, onPressed: _busy ? null : onPressed);
    NButton ghost(String label, VoidCallback onPressed) =>
        NButton.ghost(label: label, onPressed: _busy ? null : onPressed);
    NButton cancel(String label) => NButton.danger(
      label: label,
      onPressed: _busy ? null : () => _cancel(o),
    );
    void complete() => _act(OrderAction.complete, l10n.thanksConfirming);

    if (o.selling) {
      return switch (status) {
        OrderStatus.requested => [
          if (o.amount != null)
            [
              main(
                l10n.acceptFor(l10n.pkr(o.amount!)),
                () => _act(
                  OrderAction.accept,
                  l10n.orderAcceptedToast(_first(o)),
                ),
              ),
            ],
          [
            o.amount == null
                ? main(l10n.sendQuote, () => _sendQuote(o))
                : ghost(l10n.sendQuote, () => _sendQuote(o)),
            ghost(l10n.decline, () => _decline(o)),
          ],
        ],
        OrderStatus.quoted => [
          [
            if (o.quotes < 2) ghost(l10n.changeQuote, () => _sendQuote(o)),
            cancel(l10n.withdrawQuote),
          ],
        ],
        OrderStatus.accepted => [
          [cancel(l10n.cancel)],
        ],
        OrderStatus.scheduled => [
          [
            if (o.canStart)
              main(
                l10n.startWork,
                () => _act(OrderAction.start, l10n.workStarted),
              ),
            if (o.due)
              ghost(l10n.markCompleted, complete)
            else
              cancel(l10n.cancelBooking),
          ],
        ],
        OrderStatus.inProgress => [
          [main(l10n.markCompleted, complete)],
        ],
        _ => const [],
      };
    }
    final service = nearbyStore.serviceById(o.listingId);
    return switch (status) {
      OrderStatus.requested => [
        [cancel(l10n.cancelRequest)],
      ],
      OrderStatus.quoted => [
        [
          if (!o.quoteOver) main(l10n.reviewQuote, () => _reviewQuote(o)),
          cancel(l10n.cancelRequest),
        ],
      ],
      OrderStatus.accepted => [
        [main(l10n.pickDate, () => _schedule(o)), cancel(l10n.cancel)],
      ],
      OrderStatus.scheduled => [
        [
          if (o.due) main(l10n.confirmCompleted, complete),
          cancel(l10n.cancelBooking),
        ],
      ],
      OrderStatus.inProgress => [
        [main(l10n.confirmCompleted, complete)],
      ],
      OrderStatus.completed => [
        [
          main(
            l10n.leaveReview,
            () => openPage<void>(context, ReviewPage(order: o)),
          ),
        ],
      ],
      _ => [
        if (service != null && service.active && service.workDays.isNotEmpty)
          [
            ghost(
              l10n.requestAgain,
              () =>
                  openPage<void>(context, ServiceRequestPage(service: service)),
            ),
          ],
      ],
    };
  }

  Future<void> _sendQuote(ServiceOrder o) async {
    var amount = 0;
    var included = '';
    final sent = await showNSheet<bool>(
      context,
      title: context.l10n.sendAQuote,
      builder: (context, setState) => [
        NSheetNote(context.l10n.quoteFor(o.title, _first(o))),
        NField(
          label: context.l10n.fixedPricePkr,
          hint: context.l10n.quoteHint,
          keyboardType: TextInputType.number,
          action: TextInputAction.next,
          onChanged: (v) => setState(() => amount = wholeRupees(v)),
        ),
        NField(
          label: context.l10n.includedOptional,
          hint: context.l10n.includedHint(context.l10n.pkr(1500)),
          maxLength: 160,
          action: TextInputAction.done,
          onChanged: (v) => included = v.clean,
        ),
        NButton(
          label: context.l10n.sendQuote,
          onPressed: amount > 0 ? () => Navigator.of(context).pop(true) : null,
        ),
      ],
    );
    if (sent != true || !mounted) return;
    await _act(
      OrderAction.quote,
      context.l10n.quoteSent(context.l10n.pkr(amount)),
      amount: amount,
      text: included.isEmpty ? null : included,
    );
  }

  Future<void> _reviewQuote(ServiceOrder o) async {
    final l10n = context.l10n;
    final amount = l10n.pkr(o.amount!);
    final accept = await showNSheet<bool>(
      context,
      title: l10n.quotation,
      builder: (context, _) => [
        Text(amount, style: figtree(28, w: 700, color: context.colors.text)),
        const SizedBox(height: 4),
        if (o.included != null) NMeta(l10n.orderIncluded(o.included!)),
        NMeta(l10n.quotationTerms(_first(o), l10n.dayText(o.quoteUntil!))),
        const SizedBox(height: 12),
        NButton(
          label: l10n.acceptAmount(amount),
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 8),
        NButton.ghost(
          label: l10n.decline,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
    if (accept == null || !mounted) return;
    accept
        ? await _act(OrderAction.accept, l10n.quoteAccepted, amount: o.amount)
        : await _decline(o);
  }

  /// A request as the provider, a quote as the customer.
  Future<void> _decline(ServiceOrder o) async {
    final l10n = context.l10n;
    var reason = '';
    final yes = await showNSheet<bool>(
      context,
      title: o.selling
          ? l10n.declineRequestQuestion
          : l10n.declineQuoteQuestion,
      builder: (context, _) => [
        NSheetNote(
          o.selling
              ? l10n.declineRequestNote(_first(o))
              : l10n.declineQuoteNote(_first(o)),
        ),
        NField(
          label: l10n.reasonOptional,
          hint: l10n.reasonHint,
          maxLength: 200,
          multiline: true,
          onChanged: (v) => reason = v.clean,
        ),
        NButton.danger(
          label: o.selling ? l10n.declineRequest : l10n.declineQuote,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 10),
        NButton.ghost(
          label: o.selling ? l10n.keepRequest : l10n.keepQuote,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
    if (yes != true) return;
    await _act(
      OrderAction.decline,
      o.selling ? l10n.requestDeclined : l10n.quoteDeclined,
      text: reason.isEmpty ? null : reason,
    );
  }

  Future<void> _schedule(ServiceOrder o) async {
    final l10n = context.l10n;
    if (o.workDays.isEmpty) return toast(context, l10n.noBookings);
    DateTime? day;
    int? hour;
    DateTime? at() => day == null || hour == null
        ? null
        : DateTime(day!.year, day!.month, day!.day, hour!);
    final picked = await showNSheet<DateTime>(
      context,
      title: l10n.pickDate,
      builder: (context, setState) => [
        NFormRow(
          label: l10n.date,
          child: NPickField(
            value: day == null ? null : l10n.dayText(day!),
            placeholder: l10n.datePlaceholder,
            icon: NIcons.cal,
            onTap: () async {
              final d = await pickDay(context, initial: day, days: o.workDays);
              if (d != null) setState(() => day = d);
            },
          ),
        ),
        NLabel(l10n.time),
        NChipRow(
          chips: [
            for (final h in const [8, 10, 13, 16, 18])
              NChip(
                label: l10n.clock(DateTime(2024, 1, 1, h)),
                selected: h == hour,
                onTap: () => setState(() => hour = h),
              ),
          ],
        ),
        const SizedBox(height: 14),
        NButton(
          label: l10n.confirmBooking,
          onPressed: at()?.isAfter(DateTime.now()) ?? false
              ? () => Navigator.of(context).pop(at())
              : null,
        ),
      ],
    );
    if (picked == null) return;
    await _act(
      OrderAction.schedule,
      l10n.bookedToast(l10n.dayTime(picked)),
      at: picked,
    );
  }

  Future<void> _cancel(ServiceOrder o) async {
    final l10n = context.l10n;
    final booked = o.status == OrderStatus.scheduled;
    final yes = await confirmSheet(
      context,
      title: booked
          ? l10n.cancelBookingQuestion(l10n.dayTime(o.scheduledAt!))
          : l10n.cancelRequestQuestion,
      note: booked
          ? l10n.cancelBookingNote(_first(o))
          : l10n.cancelRequestNote(_first(o)),
      confirm: booked ? l10n.cancelBooking : l10n.cancelRequest,
      cancel: booked ? l10n.keepBooking : l10n.keepRequest,
    );
    if (!yes) return;
    await _act(
      OrderAction.cancel,
      booked ? l10n.bookingCancelled : l10n.requestCancelled,
    );
  }
}

/// What was typed as a price, 0 when it is none. The database takes up to ten
/// million.
int wholeRupees(String text) {
  final n = int.tryParse(text.trim().replaceAll(',', '')) ?? 0;
  return n < 0 || n > 10000000 ? 0 : n;
}

/// The provider answers the review of an order, once. True when it was sent.
Future<bool> showReplySheet(BuildContext context, String orderId) async {
  final l10n = context.l10n;
  var text = '';
  final send = await showNSheet<bool>(
    context,
    title: l10n.replyToReview,
    builder: (context, setState) => [
      NField(
        label: l10n.yourReply,
        hint: l10n.yourReplyHint,
        maxLength: 300,
        multiline: true,
        onChanged: (v) => setState(() => text = v.clean),
      ),
      NButton(
        label: l10n.postReply,
        onPressed: text.isEmpty ? null : () => Navigator.of(context).pop(true),
      ),
    ],
  );
  if (send != true) return false;
  var said = l10n.replyPosted;
  var ok = true;
  try {
    await orderData.reply(orderId, text);
  } on Failure catch (f) {
    ok = false;
    said = l10n.failure(f);
  }
  await orderStore.load();
  if (context.mounted) toast(context, said);
  return ok;
}

enum _Mark { done, current, todo, ended }

/// The steps that were made, then the ones still ahead.
class _Stepper extends StatelessWidget {
  const _Stepper({required this.order});

  final ServiceOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final o = order;
    // Of two quotes the last one counts.
    final made = {for (final s in o.steps) s.status: s};
    final steps = [
      for (final s in made.values)
        (
          l10n.orderStatus(s.status),
          [
            l10n.dayTime(s.at),
            s.mine ? l10n.you : o.other,
            if (s.status == OrderStatus.quoted && o.amount != null)
              l10n.pkr(o.amount!),
          ].join(' · '),
          s.status.ended
              ? _Mark.ended
              : s.status == o.status && s.status != OrderStatus.reviewed
              ? _Mark.current
              : _Mark.done,
        ),
      if (!o.status.ended)
        for (final s in OrderStatus.values)
          if (!s.ended &&
              s.index > o.status.index &&
              // A fixed price needs no quote.
              (s != OrderStatus.quoted || o.amount == null))
            (l10n.orderStatus(s), null, _Mark.todo),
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
      _Mark.ended => (_red, _red),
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

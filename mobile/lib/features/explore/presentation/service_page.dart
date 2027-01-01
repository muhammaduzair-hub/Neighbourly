import 'package:flutter/material.dart';

import '../../../core/data/text.dart';
import '../../../core/data/once.dart';
import '../../../core/data/failure.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../orders/data/order_repository.dart';
import '../../orders/order_store.dart';
import '../../orders/presentation/order_page.dart';
import '../data/service_repository.dart';
import '../nearby_store.dart';

/// A service with the reviews of its provider. On their own page the provider
/// can answer reviews.
class ServicePage extends StatefulWidget {
  const ServicePage({super.key, required this.service});

  final Service service;

  @override
  State<ServicePage> createState() => _ServicePageState();
}

class _ServicePageState extends State<ServicePage> {
  /// Null while loading and after a failure.
  List<ServiceReview>? _reviews;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await serviceData.reviews(widget.service.providerId);
      if (mounted) setState(() => _reviews = list);
    } on Failure {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _menu(Service s) async {
    final blocked = await showNeighbourMenu(
      context,
      type: 'service',
      id: s.id,
      authorId: s.providerId,
      who: s.who,
    );
    if (blocked && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reviews = _reviews;
    return ListenableBuilder(
      listenable: nearbyStore,
      builder: (context, _) {
        final s = nearbyStore.serviceById(widget.service.id) ?? widget.service;
        final rating = l10n.ratingOf(s);
        return SubPage(
          title: l10n.service,
          trailing: s.mine
              ? null
              : NIconButton(
                  icon: NIcons.dots,
                  tooltip: l10n.moreOptions,
                  onPressed: () => _menu(s),
                ),
          children: [
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NPill(l10n.categoryName(s.category)),
                  const SizedBox(height: 10),
                  NName(s.title, size: 17),
                  const SizedBox(height: 10),
                  NBeside(
                    align: CrossAxisAlignment.center,
                    end: rating == null ? null : NPill(rating, star: true),
                    child: Text(
                      l10n.servicePrice(s),
                      style: figtree(
                        16,
                        w: 700,
                        color: context.colors.text,
                        tabular: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  NBody(s.text, plain: true),
                  if (s.media.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    NPhotos(paths: s.media, who: s.who),
                  ],
                  const SizedBox(height: 12),
                  NMeta(
                    s.workDays.isEmpty
                        ? l10n.noBookings
                        : l10n.worksOn(l10n.dayNames(s.workDays)),
                  ),
                ],
              ),
            ),
            NCard(
              child: NPersonRow(
                initials: initialsOf(s.who),
                name: s.who,
                photo: s.mine ? store.avatar : s.avatar,
                meta: [
                  if (s.area.isNotEmpty) s.area,
                  if (!s.mine) l10n.kmAway(s.km),
                ].join(' · '),
                avatarSize: 34,
              ),
            ),
            if (!s.mine)
              NButton(
                label: l10n.requestThisService,
                onPressed: s.workDays.isEmpty
                    ? null
                    : () => openPage<void>(
                        context,
                        ServiceRequestPage(service: s),
                      ),
              ),
            Padding(
              padding: EdgeInsets.only(top: s.mine ? 2 : 16, bottom: 8),
              child: NName(l10n.reviewsTitle(reviews?.length ?? s.reviews)),
            ),
            if (_failed)
              NEmptyState(
                message: l10n.listNotLoaded,
                action: NButton.ghost(
                  label: l10n.tryAgain,
                  expand: false,
                  onPressed: () {
                    setState(() => _failed = false);
                    _load();
                  },
                ),
              )
            else if (reviews == null)
              const NLoading()
            else if (reviews.isEmpty)
              NMeta(l10n.noReviewsYet),
            for (final r in reviews ?? const <ServiceReview>[])
              NCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      spacing: 10,
                      children: [
                        Flexible(child: NName(r.who)),
                        NStars(r.stars),
                      ],
                    ),
                    const SizedBox(height: 6),
                    NBody(r.text, plain: true),
                    const SizedBox(height: 6),
                    if (r.reply != null)
                      NComment(who: l10n.providerReply, text: r.reply!),
                    if (s.mine && r.reply == null)
                      NLink(
                        l10n.reply,
                        onTap: () async {
                          if (await showReplySheet(context, r.orderId)) _load();
                        },
                      )
                    else if (!s.mine)
                      NLink(
                        l10n.report,
                        muted: true,
                        onTap: () => showReportSheet(
                          context,
                          type: 'review',
                          id: r.orderId,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class NStars extends StatelessWidget {
  const NStars(this.stars, {super.key});

  final int stars;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.starsCount(stars),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < stars; i++)
          const NIcon(
            NIcons.star,
            size: 16.9,
            color: AppColors.star,
            filled: true,
          ),
      ],
    ),
  );
}

/// Asks a provider to do a job: date, part of the day and a note.
class ServiceRequestPage extends StatefulWidget {
  const ServiceRequestPage({super.key, required this.service});

  final Service service;

  @override
  State<ServiceRequestPage> createState() => _ServiceRequestPageState();
}

class _ServiceRequestPageState extends State<ServiceRequestPage> {
  /// Stays the same when it is sent again, so there is never a second order.
  final _id = newId();

  /// As the customer sees it. Only changes when they are told.
  late Service _service = widget.service;
  final _note = TextEditingController();
  DateTime? _date;
  String? _part;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ready = _date != null && _part != null;
    return SubPage(
      title: l10n.requestService,
      footer: [
        NButton(
          label: l10n.sendRequest,
          busy: _busy,
          onPressed: ready ? _send : null,
        ),
      ],
      children: [
        NCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NName(_service.title),
              NMeta('${_service.who} · ${l10n.servicePrice(_service)}'),
            ],
          ),
        ),
        NFormRow(
          label: l10n.preferredDate,
          child: NPickField(
            value: _date == null ? null : l10n.dayText(_date!),
            placeholder: l10n.datePlaceholder,
            icon: NIcons.cal,
            onTap: () async {
              final d = await pickDay(
                context,
                initial: _date,
                days: _service.workDays,
              );
              if (d != null) setState(() => _date = d);
            },
          ),
        ),
        NLabel(l10n.preferredTime),
        NChipRow(
          chips: [
            for (final p in const ['morning', 'afternoon', 'evening'])
              NChip(
                label: l10n.dayPart(p),
                selected: p == _part,
                onTap: () => setState(() => _part = p),
              ),
          ],
        ),
        const SizedBox(height: 14),
        NField(
          label: l10n.needOptional,
          hint: l10n.needOptionalHint,
          help: l10n.needOptionalHelp,
          controller: _note,
          maxLength: 500,
          showCount: true,
          multiline: true,
        ),
        NNeed(
          ready ? l10n.readyToSend : l10n.chooseDateTime,
          ok: ready,
          top: 0,
        ),
      ],
    );
  }

  Future<void> _send() async {
    final l10n = context.l10n;
    final note = _note.text.clean;
    setState(() => _busy = true);
    try {
      await orderData.request(
        _id,
        _service.id,
        day: _date!,
        part: _part!,
        price: _service.price,
        note: note.isEmpty ? null : note,
      );
    } on Failure catch (f) {
      final said = f == Failure.changed ? await _refresh() : l10n.failure(f);
      if (!mounted) return;
      setState(() => _busy = false);
      return toast(context, said);
    }
    await orderStore.load();
    if (!mounted) return;
    toast(context, l10n.requestSentTo(_service.who.split(' ').first));
    Navigator.of(context).pop();
  }

  /// Shows the new price, to send it again or not. Returns what to say.
  Future<String> _refresh() async {
    final l10n = context.l10n;
    try {
      await nearbyStore.syncServices();
    } on Failure catch (f) {
      return l10n.failure(f);
    }
    final now = nearbyStore.serviceById(_service.id);
    if (now == null) return l10n.changedMeanwhile;
    _service = now;
    return l10n.priceChanged;
  }
}

/// Date picker for bookings: today up to a year ahead, only on these [days]
/// of the week (1 is Monday) if there are any.
Future<DateTime?> pickDay(
  BuildContext context, {
  DateTime? initial,
  Set<int> days = const {},
}) {
  bool open(DateTime d) => days.isEmpty || days.contains(d.weekday);
  final now = DateTime.now();
  return showDatePicker(
    context: context,
    initialDate:
        initial ??
        [for (var i = 0; i < 7; i++) DateTime(now.year, now.month, now.day + i)]
            .firstWhere(open),
    firstDate: now,
    lastDate: now.add(const Duration(days: 365)),
    selectableDayPredicate: open,
  );
}

/// A day, then a time on it.
Future<DateTime?> pickDayTime(BuildContext context, {DateTime? initial}) async {
  final day = await pickDay(context, initial: initial);
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: initial == null
        ? const TimeOfDay(hour: 10, minute: 0)
        : TimeOfDay.fromDateTime(initial),
  );
  if (time == null) return null;
  return DateTime(day.year, day.month, day.day, time.hour, time.minute);
}

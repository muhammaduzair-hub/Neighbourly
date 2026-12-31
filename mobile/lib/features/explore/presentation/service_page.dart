import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';

/// A provider's public page. With [own] the provider can answer reviews.
class ServicePage extends StatelessWidget {
  const ServicePage({super.key, required this.service, this.own = false});

  final MockService service;
  final bool own;

  @override
  Widget build(BuildContext context) {
    final s = service;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SubPage(
        title: s.title.split(' — ').first,
        children: [
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NName(s.title, size: 17),
                const SizedBox(height: 4),
                NMeta(s.area),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  spacing: 10,
                  children: [
                    Flexible(
                      child: Text(
                        s.price,
                        style: figtree(
                          16,
                          w: 700,
                          color: context.colors.text,
                          tabular: true,
                        ),
                      ),
                    ),
                    NPill(s.rating),
                  ],
                ),
              ],
            ),
          ),
          if (!own)
            NButton(
              label: context.l10n.requestThisService,
              onPressed: () =>
                  openPage(context, ServiceRequestPage(service: s)),
            ),
          Padding(
            padding: EdgeInsets.only(top: own ? 2 : 16, bottom: 8),
            child: NName(context.l10n.reviewsTitle(s.reviews.length)),
          ),
          if (s.reviews.isEmpty) NMeta(context.l10n.noReviewsYet),
          for (final r in s.reviews)
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      NName(r.who),
                      Semantics(
                        label: context.l10n.starsCount(r.stars),
                        child: Row(
                          children: [
                            for (var i = 0; i < r.stars; i++)
                              const NIcon(
                                NIcons.star,
                                size: 16.9,
                                color: AppColors.star,
                                filled: true,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  NBody(r.text),
                  const SizedBox(height: 6),
                  if (r.reply != null)
                    NComment(who: context.l10n.providerReply, text: r.reply!)
                  else if (own)
                    NLink(context.l10n.reply, onTap: () => _reply(context, r)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _reply(BuildContext context, Review review) async {
    var text = '';
    final reply = await showNSheet<String>(
      context,
      title: context.l10n.replyToReview,
      builder: (context, setState) => [
        NField(
          label: context.l10n.yourReply,
          hint: context.l10n.yourReplyHint,
          maxLength: 300,
          multiline: true,
          onChanged: (v) => setState(() => text = v.trim()),
        ),
        NButton(
          label: context.l10n.postReply,
          onPressed: text.isEmpty
              ? null
              : () => Navigator.of(context).pop(text),
        ),
      ],
    );
    if (reply == null) return;
    store.update(() => review.reply = reply);
    if (context.mounted) toast(context, context.l10n.replyPosted);
  }
}

/// Asks a provider for a quote: date, part of the day and a note.
class ServiceRequestPage extends StatefulWidget {
  const ServiceRequestPage({super.key, required this.service});

  final MockService service;

  @override
  State<ServiceRequestPage> createState() => _ServiceRequestPageState();
}

class _ServiceRequestPageState extends State<ServiceRequestPage> {
  DateTime? _date;
  String? _time;

  @override
  Widget build(BuildContext context) {
    final ready = _date != null && _time != null;
    return SubPage(
      title: context.l10n.requestService,
      footer: [
        NButton(
          label: context.l10n.sendRequest,
          onPressed: ready ? _send : null,
        ),
      ],
      children: [
        NCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NName(widget.service.title),
              NMeta(widget.service.price),
            ],
          ),
        ),
        NFormRow(
          label: context.l10n.preferredDate,
          child: NPickField(
            value: _date == null ? null : context.l10n.dayText(_date!),
            placeholder: context.l10n.datePlaceholder,
            icon: NIcons.cal,
            onTap: () async {
              final d = await pickDay(context, initial: _date);
              if (d != null) setState(() => _date = d);
            },
          ),
        ),
        NLabel(context.l10n.preferredTime),
        NChipRow(
          chips: [
            for (final t in [
              context.l10n.morning,
              context.l10n.afternoon,
              context.l10n.evening,
            ])
              NChip(
                label: t,
                selected: t == _time,
                onTap: () => setState(() => _time = t),
              ),
          ],
        ),
        const SizedBox(height: 14),
        NField(
          label: context.l10n.needOptional,
          hint: context.l10n.needOptionalHint,
          help: context.l10n.needOptionalHelp,
          maxLength: 500,
          showCount: true,
          multiline: true,
        ),
        NNeed(
          ready ? context.l10n.readyToSend : context.l10n.chooseDateTime,
          ok: ready,
          top: 0,
        ),
      ],
    );
  }

  void _send() {
    final who = widget.service.title.split(' ').first;
    toast(context, context.l10n.requestSentTo(who));
    Navigator.of(context).pop();
  }
}

/// Date picker for bookings: today up to a year ahead.
Future<DateTime?> pickDay(BuildContext context, {DateTime? initial}) {
  final now = DateTime.now();
  return showDatePicker(
    context: context,
    initialDate: initial ?? now,
    firstDate: now,
    lastDate: now.add(const Duration(days: 365)),
  );
}

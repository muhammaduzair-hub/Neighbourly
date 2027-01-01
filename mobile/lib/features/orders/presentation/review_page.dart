import 'package:flutter/material.dart';

import '../../../core/data/text.dart';
import '../../../core/data/failure.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../data/order_repository.dart';
import '../order_store.dart';

/// Rates a completed order: stars, at least 20 characters, and "hire again".
class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.order});

  final ServiceOrder order;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  int _stars = 0;
  String _text = '';
  String? _again;
  bool _busy = false;

  Future<void> _publish() async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await orderData.review(
        widget.order.id,
        _stars,
        _text,
        again: _again == null ? null : _again == l10n.yes,
      );
    } on Failure catch (f) {
      if (!mounted) return;
      setState(() => _busy = false);
      return toast(context, l10n.failure(f));
    }
    await orderStore.load();
    if (!mounted) return;
    toast(context, l10n.reviewPublished);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final words = [
      l.ratingPoor,
      l.ratingFair,
      l.ratingGood,
      l.ratingVeryGood,
      l.ratingExcellent,
    ];
    final short = 20 - _text.runes.length;
    final missing = [
      if (_stars == 0) context.l10n.needStars,
      if (short > 0) l.needReviewText(short),
    ];
    return SubPage(
      title: context.l10n.leaveReview,
      children: [
        NCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NName(widget.order.title),
              NMeta(context.l10n.completedSuffix(widget.order.other)),
            ],
          ),
        ),
        NFormRow(
          label: context.l10n.yourRating,
          hint: _stars == 0
              ? context.l10n.tapStar
              : context.l10n.ratingWord(_stars, words[_stars - 1]),
          child: Row(
            spacing: 6,
            children: [
              for (var i = 1; i <= 5; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == _stars,
                    label: context.l10n.starsCount(i),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _stars = i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Center(
                          child: NIcon(
                            NIcons.star,
                            size: 44.2,
                            filled: true,
                            color: i <= _stars ? AppColors.star : c.line,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        NField(
          label: context.l10n.writtenReview,
          hint: context.l10n.reviewHint,
          help: context.l10n.reviewHelp,
          maxLength: 800,
          showCount: true,
          multiline: true,
          onChanged: (v) => setState(() => _text = v.clean),
        ),
        NFormRow(
          label: context.l10n.hireAgain,
          child: NSegPick(
            options: [l.yes, l.no],
            selected: _again,
            onChanged: (v) => setState(() => _again = v),
          ),
        ),
        NNeed(
          missing.isEmpty
              ? context.l10n.readyToPublish
              : missing.length == 1
              ? l.toPublishOne(missing.first)
              : l.toPublishTwo(missing.first, missing.last),
          ok: missing.isEmpty,
          top: 0,
        ),
        const SizedBox(height: 12),
        NButton(
          label: context.l10n.publishReview,
          busy: _busy,
          onPressed: missing.isEmpty ? _publish : null,
        ),
        const SizedBox(height: 12),
        NMeta(
          l.reviewEditNote(widget.order.other.split(' ').first),
          align: TextAlign.center,
        ),
      ],
    );
  }
}

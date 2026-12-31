import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';

/// Rates a completed order: stars, at least 20 characters, and "hire again".
class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  int _stars = 0;
  String _text = '';
  String? _again;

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
    final short = 20 - _text.length;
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
              NName(store.order.title),
              NMeta(context.l10n.completedSuffix(store.order.who)),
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
          onChanged: (v) => setState(() => _text = v.trim()),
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
          onPressed: missing.isNotEmpty
              ? null
              : () {
                  store.setOrder(OrderStatus.reviewed);
                  toast(context, context.l10n.reviewPublished);
                  Navigator.of(context).pop();
                },
        ),
        const SizedBox(height: 12),
        NMeta(context.l10n.reviewEditNote, align: TextAlign.center),
      ],
    );
  }
}

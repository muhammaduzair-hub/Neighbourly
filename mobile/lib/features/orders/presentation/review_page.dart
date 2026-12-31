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
  static const _words = ['Poor', 'Fair', 'Good', 'Very good', 'Excellent'];
  int _stars = 0;
  String _text = '';
  String? _again;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final short = 20 - _text.length;
    final missing = [
      if (_stars == 0) 'a star rating',
      if (short > 0) '$short more characters of review',
    ];
    return SubPage(
      title: 'Leave a review',
      children: [
        NCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NName(store.order.title),
              NMeta('${store.order.who} · completed'),
            ],
          ),
        ),
        NFormRow(
          label: 'Your rating',
          hint: _stars == 0
              ? 'Tap a star. Ratings are shown on the provider’s profile.'
              : '$_stars of 5 · ${_words[_stars - 1]}',
          child: Row(
            spacing: 6,
            children: [
              for (var i = 1; i <= 5; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == _stars,
                    label: '$i star${i == 1 ? '' : 's'}',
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
          label: 'Written review',
          hint: 'What went well? What would help the next neighbour?',
          help: 'At least 20 characters. Be specific and fair.',
          maxLength: 800,
          showCount: true,
          multiline: true,
          onChanged: (v) => setState(() => _text = v.trim()),
        ),
        NFormRow(
          label: 'Would you hire again? (optional)',
          child: NSegPick(
            options: const ['Yes', 'No'],
            selected: _again,
            onChanged: (v) => setState(() => _again = v),
          ),
        ),
        NNeed(
          missing.isEmpty
              ? 'Ready to publish.'
              : 'To publish, add ${missing.join(' and ')}.',
          ok: missing.isEmpty,
          top: 0,
        ),
        const SizedBox(height: 12),
        NButton(
          label: 'Publish review',
          onPressed: missing.isNotEmpty
              ? null
              : () {
                  store.setOrder(OrderStatus.reviewed);
                  toast(
                    context,
                    'Review published. Thank you for helping neighbours choose well.',
                  );
                  Navigator.of(context).pop();
                },
        ),
        const SizedBox(height: 12),
        const NMeta(
          'Reviews can be edited for 24 hours after posting. Reports go to moderators.',
          align: TextAlign.center,
        ),
      ],
    );
  }
}

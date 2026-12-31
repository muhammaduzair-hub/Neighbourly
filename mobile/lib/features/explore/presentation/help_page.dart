import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';

/// Icon for a service or help category.
NIcons categoryIcon(String category) => switch (category) {
  'Electrician' => NIcons.bolt,
  'Home tutor' => NIcons.book,
  'Home chef' => NIcons.chef,
  'Plumber' => NIcons.drop,
  'Cleaning' => NIcons.broom,
  'Tools & DIY' => NIcons.wrench,
  'Moving help' => NIcons.sofa,
  'Plants & pets' => NIcons.paw,
  _ => NIcons.hands,
};

/// One help request with its offers. The author picks a helper; others offer.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key, required this.help});

  final MockHelp help;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final h = help;
        return SubPage(
          title: h.mine ? 'Your request' : 'Help request',
          footer: _footer(context),
          children: [
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 10,
                    children: [
                      NPill(h.cat),
                      Flexible(
                        child: NMeta('${kmText(h.km)} km away · ${h.when}'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NName(h.title, size: 17),
                  const SizedBox(height: 12),
                  NBody(h.desc),
                  const SizedBox(height: 12),
                  NMeta('Preferred: ${h.preferred}'),
                ],
              ),
            ),
            NCard(
              child: NPersonRow(
                initials: h.initials,
                name: h.who,
                meta: '${kmText(h.km)} km away · Member since 2025',
                avatarSize: 34,
              ),
            ),
            if (h.resolved) const NAlert('Resolved · thanks sent'),
            Padding(
              padding: EdgeInsets.only(top: h.resolved ? 2 : 0, bottom: 8),
              child: NName(
                h.mine ? 'Responses' : 'Responses (${h.responses.length})',
              ),
            ),
            if (h.responses.isEmpty)
              const NEmptyState(
                message: 'No responses yet. Neighbours nearby will see this.',
              ),
            for (final r in h.responses)
              NCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NPersonRow(
                      initials: r.initials,
                      name: r.who,
                      meta: r.status,
                      avatarSize: 34,
                      trailing: h.mine && !h.resolved && r.status == 'Offered'
                          ? NButton(
                              label: 'Choose helper',
                              small: true,
                              onPressed: () => _choose(context, r),
                            )
                          : null,
                    ),
                    const SizedBox(height: 8),
                    NBody(r.text),
                  ],
                ),
              ),
            if (!h.mine)
              const NHint(
                'Your exact address is shared only with the person you choose.',
                top: 0,
              ),
          ],
        );
      },
    );
  }

  List<Widget> _footer(BuildContext context) {
    if (!help.mine) {
      return [
        if (!help.resolved)
          NButton(label: 'I can help', onPressed: () => _offer(context)),
      ];
    }
    if (!help.resolved) {
      return [
        NButton(
          label: 'Mark resolved',
          onPressed: () {
            store.update(() => help.resolved = true);
            toast(context, 'Marked resolved. Thank your helper.');
          },
        ),
      ];
    }
    final helper = help.responses
        .where((r) => r.status == 'Accepted')
        .firstOrNull;
    return [
      NButton.ghost(
        label: 'Thank ${helper?.who.split(' ').first ?? 'helper'}',
        onPressed: () =>
            toast(context, 'Thanks sent. You can leave a short review too.'),
      ),
    ];
  }

  Future<void> _offer(BuildContext context) async {
    var text = '';
    final sent = await showNSheet<String>(
      context,
      title: 'Offer to help',
      builder: (context, setState) => [
        NField(
          label: 'Your message',
          hint: 'When can you help, and what will you bring?',
          help: 'Your first name is shown with your offer.',
          maxLength: 280,
          showCount: true,
          multiline: true,
          onChanged: (v) => setState(() => text = v.trim()),
        ),
        NButton(
          label: 'Send offer',
          onPressed: text.isEmpty
              ? null
              : () => Navigator.of(context).pop(text),
        ),
      ],
    );
    if (sent == null) return;
    store.update(
      () => help.responses.add(
        HelpResponse(store.name, store.initials, sent, 'Offered'),
      ),
    );
    if (context.mounted) {
      toast(context, 'Offer sent. The author will see it in responses.');
    }
  }

  Future<void> _choose(BuildContext context, HelpResponse picked) async {
    final first = picked.who.split(' ').first;
    final yes = await confirmSheet(
      context,
      title: 'Share your address with $first?',
      note: 'Only $first will see your exact address. Other offers close.',
      confirm: 'Share and choose',
      danger: false,
    );
    if (!yes) return;
    store.update(() {
      for (final r in help.responses) {
        if (r == picked) {
          r.status = 'Accepted';
        } else if (r.status == 'Offered') {
          r.status = 'Closed';
        }
      }
    });
    if (context.mounted) {
      toast(context, '$first chosen. Your address is shared with them only.');
    }
  }
}

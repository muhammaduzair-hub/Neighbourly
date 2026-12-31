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
          title: h.mine ? context.l10n.yourRequest : context.l10n.helpRequest,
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
                      NPill(context.l10n.categoryName(h.cat)),
                      Flexible(
                        child: NMeta(
                          '${context.l10n.kmAway(h.km)} · ${h.when}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NName(h.title, size: 17),
                  const SizedBox(height: 12),
                  NBody(h.desc),
                  const SizedBox(height: 12),
                  NMeta(context.l10n.preferred(h.preferred)),
                ],
              ),
            ),
            NCard(
              child: NPersonRow(
                initials: h.initials,
                name: h.who,
                meta:
                    '${context.l10n.kmAway(h.km)} · ${context.l10n.memberSince(2025)}',
                avatarSize: 34,
              ),
            ),
            if (h.resolved) NAlert(context.l10n.resolvedThanks),
            Padding(
              padding: EdgeInsets.only(top: h.resolved ? 2 : 0, bottom: 8),
              child: NName(
                h.mine
                    ? context.l10n.responses
                    : context.l10n.responsesTitle(h.responses.length),
              ),
            ),
            if (h.responses.isEmpty)
              NEmptyState(message: context.l10n.noResponsesYet),
            for (final r in h.responses)
              NCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NPersonRow(
                      initials: r.initials,
                      name: r.who,
                      meta: context.l10n.offerStatus(r.status),
                      avatarSize: 34,
                      trailing: h.mine && !h.resolved && r.status == 'Offered'
                          ? NButton(
                              label: context.l10n.chooseHelper,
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
            if (!h.mine) NHint(context.l10n.addressOnlyChosen, top: 0),
          ],
        );
      },
    );
  }

  List<Widget> _footer(BuildContext context) {
    if (!help.mine) {
      return [
        if (!help.resolved)
          NButton(
            label: context.l10n.iCanHelp,
            onPressed: () => _offer(context),
          ),
      ];
    }
    if (!help.resolved) {
      return [
        NButton(
          label: context.l10n.markResolved,
          onPressed: () {
            store.update(() => help.resolved = true);
            toast(context, context.l10n.markedResolved);
          },
        ),
      ];
    }
    final helper = help.responses
        .where((r) => r.status == 'Accepted')
        .firstOrNull;
    return [
      NButton.ghost(
        label: helper == null
            ? context.l10n.thankHelper
            : context.l10n.thankName(helper.who.split(' ').first),
        onPressed: () => toast(context, context.l10n.thanksSent),
      ),
    ];
  }

  Future<void> _offer(BuildContext context) async {
    var text = '';
    final sent = await showNSheet<String>(
      context,
      title: context.l10n.offerToHelp,
      builder: (context, setState) => [
        NField(
          label: context.l10n.yourMessage,
          hint: context.l10n.offerHint,
          help: context.l10n.offerHelp,
          maxLength: 280,
          showCount: true,
          multiline: true,
          onChanged: (v) => setState(() => text = v.trim()),
        ),
        NButton(
          label: context.l10n.sendOffer,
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
      toast(context, context.l10n.offerSent);
    }
  }

  Future<void> _choose(BuildContext context, HelpResponse picked) async {
    final first = picked.who.split(' ').first;
    final yes = await confirmSheet(
      context,
      title: context.l10n.shareAddressQuestion(first),
      note: context.l10n.shareAddressNote(first),
      confirm: context.l10n.shareAndChoose,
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
      toast(context, context.l10n.helperChosen(first));
    }
  }
}

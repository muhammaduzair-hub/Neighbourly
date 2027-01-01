import 'package:flutter/material.dart';

import '../../../core/data/text.dart';
import '../../../core/data/failure.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../messages/data/chat_repository.dart';
import '../../messages/presentation/chat_page.dart';
import '../data/help_repository.dart';
import '../nearby_store.dart';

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
class HelpPage extends StatefulWidget {
  const HelpPage({super.key, required this.help});

  final HelpRequest help;

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  final _message = TextEditingController();
  final _address = TextEditingController();

  /// Null while loading and after a failure.
  List<HelpOffer>? _offers;
  bool _failed = false;
  bool _gone = false;
  bool _busy = false;

  HelpRequest get _help => nearbyStore.helpById(widget.help.id) ?? widget.help;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _message.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final [
      there as bool,
      offers as List<HelpOffer>,
    ] = await Future.wait<Object>([
      nearbyStore.syncHelp(widget.help.id),
      helpData.offers(widget.help.id),
    ]);
    if (!mounted) return;
    setState(() {
      _gone = !there;
      _offers = offers;
      _failed = false;
    });
  }

  Future<void> _open() async {
    try {
      await _load();
    } on Failure {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Makes a change, shows the new state and says how it went.
  Future<bool> _do(Future<void> Function() change, String done) async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    var said = done;
    var ok = true;
    try {
      await change();
      await _open();
    } on Failure catch (f) {
      ok = false;
      said = l10n.failure(f);
    }
    if (!mounted) return ok;
    setState(() => _busy = false);
    toast(context, said);
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([nearbyStore, store]),
      builder: (context, _) {
        final l10n = context.l10n;
        final h = _help;
        final offers = _offers;
        // Closed for the others only while the chosen one can be seen.
        final chosen = offers
            ?.where((o) => o.helperId == h.helperId)
            .firstOrNull;
        return SubPage(
          title: h.mine ? l10n.yourRequest : l10n.helpRequest,
          trailing: _gone
              ? null
              : NIconButton(
                  icon: h.mine ? NIcons.trash : NIcons.dots,
                  tooltip: h.mine ? l10n.deleteRequest : l10n.moreOptions,
                  onPressed: h.mine ? _delete : _menu,
                ),
          footer: _gone || _busy || offers == null
              ? const []
              : _footer(h, chosen),
          children: [
            if (_gone) NAlert(l10n.noLongerThere, warn: true),
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 10,
                    children: [
                      NPill(l10n.categoryName(h.category)),
                      Flexible(
                        child: NMeta(
                          [
                            if (!h.mine) l10n.kmAway(h.km),
                            l10n.ago(h.at),
                          ].join(' · '),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NName(h.title, size: 17),
                  const SizedBox(height: 12),
                  NBody(h.text, plain: true),
                  const SizedBox(height: 12),
                  if (h.media.isNotEmpty) ...[
                    NPhotos(paths: h.media, who: h.who),
                    const SizedBox(height: 12),
                  ],
                  NMeta(
                    l10n.preferred(
                      h.preferred == null
                          ? l10n.anyTime
                          : l10n.dayTime(h.preferred!),
                    ),
                  ),
                ],
              ),
            ),
            NCard(
              child: NPersonRow(
                initials: initialsOf(h.who),
                name: h.who,
                photo: h.mine ? store.avatar : h.avatar,
                meta: [
                  if (!h.mine) l10n.kmAway(h.km),
                  l10n.memberSince(h.since),
                ].join(' · '),
                avatarSize: 34,
                trailing: h.mine || _gone
                    ? null
                    : NButton.ghost(
                        label: l10n.messageAction,
                        small: true,
                        onPressed: () => openPage<void>(
                          context,
                          ChatPage.about(NearbyItem.help(h)),
                        ),
                      ),
              ),
            ),
            if (h.resolved)
              NAlert(h.thanked ? l10n.resolvedThanks : l10n.statusResolved)
            else if (h.chosenMe)
              NAlert(
                h.address == null
                    ? l10n.youWereChosen(h.who.split(' ').first)
                    : l10n.youWereChosenAt(h.who.split(' ').first, h.address!),
              ),
            Padding(
              padding: EdgeInsets.only(top: h.resolved ? 2 : 0, bottom: 8),
              child: NName(l10n.responsesTitle(offers?.length ?? h.responses)),
            ),
            if (_failed)
              NEmptyState(
                message: l10n.responsesNotLoaded,
                action: NButton.ghost(
                  label: l10n.tryAgain,
                  expand: false,
                  onPressed: () {
                    setState(() => _failed = false);
                    _open();
                  },
                ),
              )
            else if (offers == null)
              const NLoading()
            else if (offers.isEmpty)
              NEmptyState(message: l10n.noResponsesYet),
            for (final o in offers ?? const <HelpOffer>[])
              NCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NPersonRow(
                      initials: initialsOf(o.who),
                      name: o.who,
                      photo: o.avatar,
                      meta: o == chosen
                          ? l10n.offerAccepted
                          : chosen != null || h.resolved
                          ? l10n.offerClosed
                          : l10n.offerOffered,
                      avatarSize: 34,
                      trailing: h.mine && !h.resolved && chosen == null
                          ? NButton(
                              label: l10n.chooseHelper,
                              small: true,
                              onPressed: _busy ? null : () => _choose(o),
                            )
                          : null,
                    ),
                    if (h.mine && o == chosen && h.address != null) ...[
                      const SizedBox(height: 8),
                      NIconLine(NIcons.pin, h.address!),
                    ],
                    const SizedBox(height: 8),
                    NBody(o.text, plain: true),
                    if (h.mine)
                      NLink(
                        l10n.messageName(o.who.split(' ').first),
                        onTap: () => openPage<void>(
                          context,
                          ChatPage(
                            personId: o.helperId,
                            name: o.who,
                            avatar: o.avatar,
                            about: ChatAbout('help', h.id, h.title),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            if (!h.mine && !h.resolved) NHint(l10n.addressOnlyChosen, top: 0),
          ],
        );
      },
    );
  }

  List<Widget> _footer(HelpRequest h, HelpOffer? chosen) {
    final l10n = context.l10n;
    if (h.mine && !h.resolved) {
      return [
        NButton(
          label: l10n.markResolved,
          onPressed: () => _do(
            () => helpData.resolve(h.id),
            chosen == null ? l10n.markedResolvedPlain : l10n.markedResolved,
          ),
        ),
      ];
    }
    if (h.mine) {
      return [
        if (chosen != null && !h.thanked)
          NButton.ghost(
            label: l10n.thankName(chosen.who.split(' ').first),
            onPressed: () => _do(() => helpData.thank(h.id), l10n.thanksSent),
          ),
      ];
    }
    return [
      if (!h.resolved)
        if (h.offered)
          NButton.ghost(label: l10n.withdrawOffer, onPressed: _withdraw)
        else if (h.helperId == null)
          NButton(label: l10n.iCanHelp, onPressed: _offer),
    ];
  }

  /// The text stays for the next try when it could not be sent.
  Future<void> _offer() async {
    final l10n = context.l10n;
    final sent = await showNSheet<bool>(
      context,
      title: l10n.offerToHelp,
      builder: (context, setState) => [
        NField(
          label: l10n.yourMessage,
          hint: l10n.offerHint,
          help: l10n.offerHelp,
          controller: _message,
          maxLength: 280,
          showCount: true,
          multiline: true,
          onChanged: (_) => setState(() {}),
        ),
        NButton(
          label: l10n.sendOffer,
          onPressed: _message.text.clean.isEmpty
              ? null
              : () => Navigator.of(context).pop(true),
        ),
      ],
    );
    if (sent != true || !mounted) return;
    final text = _message.text.clean;
    if (await _do(() => helpData.offer(_help.id, text), l10n.offerSent)) {
      _message.clear();
    }
  }

  Future<void> _withdraw() async {
    final l10n = context.l10n;
    final yes = await confirmSheet(
      context,
      title: l10n.withdrawOfferQuestion,
      note: l10n.withdrawOfferNote,
      confirm: l10n.withdrawOffer,
    );
    if (!yes || !mounted) return;
    await _do(() => helpData.withdraw(_help.id), l10n.offerWithdrawn);
  }

  Future<void> _choose(HelpOffer picked) async {
    final l10n = context.l10n;
    final first = picked.who.split(' ').first;
    final yes = await showNSheet<bool>(
      context,
      title: l10n.chooseNameQuestion(first),
      builder: (context, _) => [
        NSheetNote(l10n.chooseNameNote(first)),
        NField(
          label: l10n.exactAddressOptional,
          controller: _address,
          maxLength: 200,
        ),
        NButton(
          label: l10n.chooseHelper,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 10),
        NButton.ghost(
          label: l10n.cancel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
    if (yes != true || !mounted) return;
    final address = _address.text.clean;
    await _do(
      () => helpData.choose(
        _help.id,
        picked.helperId,
        address.isEmpty ? null : address,
      ),
      address.isEmpty
          ? l10n.helperChosenPlain(first)
          : l10n.helperChosen(first),
    );
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final yes = await confirmSheet(
      context,
      title: l10n.deleteRequestQuestion,
      note: l10n.deleteRequestNote,
      confirm: l10n.delete,
    );
    if (!yes || !mounted) return;
    if (await _do(() => helpData.delete(_help.id), l10n.requestDeleted) &&
        mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _menu() async {
    final blocked = await showNeighbourMenu(
      context,
      type: 'help',
      id: _help.id,
      authorId: _help.authorId,
      who: _help.who,
    );
    if (blocked && mounted) Navigator.of(context).pop();
  }
}

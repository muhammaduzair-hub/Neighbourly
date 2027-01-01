import 'package:flutter/material.dart';

import '../../../core/data/text.dart';
import '../../../core/data/once.dart';
import '../../../core/data/failure.dart';
import '../../../core/data/photos.dart';
import '../../../core/share.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../messages/presentation/chat_page.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/scenes.dart';
import '../../../core/widgets/sheets.dart';
import '../../explore/nearby_store.dart';
import '../../explore/presentation/service_page.dart';
import '../../feed/data/feed_repository.dart' show PostComment;
import '../data/event_repository.dart';

/// Joins or leaves an event and says how it went. Whether there was a place
/// left is the server's answer, not what the screen showed.
Future<void> changeRsvp(BuildContext context, NearbyEvent event) async {
  final l10n = context.l10n;
  String said;
  try {
    if (event.place == 0) {
      await eventData.join(event.id);
      await reload(() => nearbyStore.syncEvent(event.id));
      final now = nearbyStore.eventById(event.id);
      // Without an answer the place is a guess from what was on screen.
      final waits = now == null || now.place == 0 ? event.full : now.waiting;
      said = waits ? l10n.joinedWaitlist : l10n.rsvpJoined;
    } else {
      await eventData.leave(event.id);
      await reload(() => nearbyStore.syncEvent(event.id));
      said = event.waiting ? l10n.leftWaitlist : l10n.rsvpCancelled;
    }
  } on Failure catch (f) {
    said = l10n.failure(f);
  }
  if (context.mounted) toast(context, said);
}

class EventPage extends StatefulWidget {
  const EventPage({super.key, required this.event});

  final NearbyEvent event;

  @override
  State<EventPage> createState() => _EventPageState();
}

class _EventPageState extends State<EventPage> {
  /// Null while loading and after a failure.
  List<PostComment>? _comments;
  List<EventPerson> _people = const [];
  bool _failed = false;
  bool _gone = false;
  bool _busy = false;

  NearbyEvent get _event =>
      nearbyStore.eventById(widget.event.id) ?? widget.event;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.event.id;
    try {
      final [
        there as bool,
        people as List<EventPerson>,
        comments as List<PostComment>,
      ] = await Future.wait<Object>([
        nearbyStore.syncEvent(id),
        eventData.people(id),
        eventData.comments(id),
      ]);
      if (!mounted) return;
      setState(() {
        _gone = !there;
        _people = people;
        _comments = comments;
        _failed = false;
      });
    } on Failure {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _rsvp() async {
    setState(() => _busy = true);
    await changeRsvp(context, _event);
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  final _retryId = RetryId();

  /// Throws on failure, so the field gives the text back.
  Future<void> _send(String text) async {
    try {
      final comment = await eventData.addComment(
        _event.id,
        store.shownName,
        text,
        _retryId.of(text),
      );
      _retryId.done();
      if (!mounted) return;
      setState(() => _comments = [...?_comments, comment]);
    } on Failure catch (f) {
      if (mounted) toast(context, context.l10n.failure(f));
      rethrow;
    }
  }

  Future<void> _deleteComment(PostComment comment) async {
    try {
      await eventData.deleteComment(comment.id);
      if (mounted) setState(() => _comments?.remove(comment));
    } on Failure catch (f) {
      if (mounted) toast(context, context.l10n.failure(f));
    }
  }

  Future<void> _menu() async {
    final blocked = await showNeighbourMenu(
      context,
      type: 'event',
      id: _event.id,
      authorId: _event.hostId,
      who: _event.host,
    );
    if (blocked && mounted) Navigator.of(context).pop();
  }

  Future<void> _openTools() async {
    await openPage<void>(context, OrganiserPage(event: _event));
    if (mounted) await _load();
  }

  Widget _footer(NearbyEvent e) {
    final l10n = context.l10n;
    final rsvp = _busy ? null : _rsvp;
    if (e.cancelled) {
      return NButton.ghost(label: l10n.eventCancelled, onPressed: null);
    }
    if (e.started) {
      return NButton.ghost(label: l10n.eventStarted, onPressed: null);
    }
    if (e.mine) {
      return NButton.ghost(label: l10n.organiserTools, onPressed: _openTools);
    }
    if (e.joined) {
      return NButton.danger(label: l10n.cancelRsvp, onPressed: rsvp);
    }
    if (e.waiting || e.full) {
      return NButton.ghost(
        label: e.waiting ? l10n.viewWaitlist : l10n.joinWaitlist,
        onPressed: () => openPage<void>(context, WaitlistPage(event: e)),
      );
    }
    return NButton(label: l10n.rsvpGoing, onPressed: rsvp);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([nearbyStore, store]),
      builder: (context, _) {
        final l10n = context.l10n;
        final e = _event;
        final c = context.colors;
        final comments = _comments;
        return SubPage(
          title: l10n.event,
          titleSize: 18,
          trailing: Row(
            spacing: 8,
            children: [
              NIconButton(
                icon: NIcons.share,
                tooltip: l10n.shareEvent,
                onPressed: () => share(
                  context,
                  text: l10n.sharedEvent(e.title, l10n.dayTime(e.at), e.area),
                ),
              ),
              if (!e.mine && !_gone)
                NIconButton(
                  icon: NIcons.dots,
                  tooltip: l10n.moreOptions,
                  onPressed: _menu,
                ),
            ],
          ),
          footer: [if (!_gone) _footer(e)],
          children: [
            if (_gone) NAlert(l10n.noLongerThere, warn: true),
            if (e.cancelled) NAlert(l10n.eventIsCancelled, warn: true),
            _Cover(event: e),
            const SizedBox(height: 14),
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NIconLine(NIcons.cal, l10n.dayTime(e.at), strong: true),
                  const SizedBox(height: 4),
                  NIconLine(
                    NIcons.pin,
                    [e.area, if (!e.mine) l10n.kmAway(e.km)].join(' · '),
                  ),
                  if (e.address != null) ...[
                    const SizedBox(height: 4),
                    NIconLine(NIcons.house, e.address!),
                  ],
                  const SizedBox(height: 4),
                  NMeta(l10n.hostedBy(e.host)),
                  if (!e.mine && !_gone)
                    NLink(
                      l10n.messageName(e.host.split(' ').first),
                      onTap: () => openPage<void>(
                        context,
                        ChatPage.about(NearbyItem.event(e)),
                      ),
                    ),
                  if (e.place == 0) NHint(l10n.addressAfterRsvp, top: 8),
                ],
              ),
            ),
            NBody(e.text, plain: true),
            const SizedBox(height: 12),
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      NName(l10n.goingCount(e.going)),
                      Flexible(
                        child: NMeta(
                          '${e.full ? l10n.full : l10n.spotsLeft(e.limit - e.going)} · ${l10n.limitOf(e.limit)}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    label: l10n.placesFilled,
                    value: l10n.placesOf(e.going, e.limit),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: ColoredBox(
                        color: c.line,
                        child: SizedBox(
                          height: 8,
                          child: AnimatedFractionallySizedBox(
                            duration: Duration(
                              milliseconds:
                                  MediaQuery.disableAnimationsOf(context)
                                  ? 0
                                  : 300,
                            ),
                            curve: const Cubic(.2, .8, .2, 1),
                            alignment: Alignment.centerLeft,
                            widthFactor: (e.going / e.limit).clamp(0, 1),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: c.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_people.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Row(
                      spacing: 10,
                      children: [
                        NAvatarStack(_people),
                        Expanded(
                          child: NMeta(
                            _people
                                .map((p) => p.name.split(' ').first)
                                .join(', '),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NName(l10n.discussion),
                  const SizedBox(height: 6),
                  if (_failed)
                    NEmptyState(
                      message: l10n.commentsNotLoaded,
                      action: NButton.ghost(
                        label: l10n.tryAgain,
                        expand: false,
                        onPressed: () {
                          setState(() => _failed = false);
                          _load();
                        },
                      ),
                    )
                  else if (comments == null)
                    const NLoading()
                  else ...[
                    if (comments.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        child: NMeta(l10n.noQuestionsYet),
                      ),
                    for (final x in comments)
                      NComment(
                        who: x.who,
                        text: x.text,
                        onDelete: x.mine ? () => _deleteComment(x) : null,
                      ),
                    const SizedBox(height: 10),
                    NInlineInput(
                      hint: e.mine ? l10n.writeMessage : l10n.askQuestion,
                      button: l10n.postAction,
                      maxLength: 300,
                      onSend: _send,
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.event});

  final NearbyEvent event;

  static final _food = RegExp('dinner|potluck|food|bbq', caseSensitive: false);

  @override
  Widget build(BuildContext context) => NPicture(
    scene: _food.hasMatch(event.title) ? NScenes.dinner : NScenes.river,
    height: 230,
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (event.cover != null)
          Image(
            image: StoredPhoto(event.cover!),
            fit: BoxFit.cover,
            semanticLabel: context.l10n.photoBy(event.host.split(' ').first),
            errorBuilder: (_, _, _) => const SizedBox(),
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [.3, 1],
              colors: [Colors.transparent, Color.fromRGBO(0, 0, 0, .72)],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              NPill(
                context.l10n.dayText(event.at),
                fill: const Color.fromRGBO(255, 255, 255, .92),
                color: const Color(0xFF111111),
              ),
              Text(
                event.title,
                // Large already, and the picture does not grow.
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(maxScaleFactor: 1.6),
                style: figtree(22, w: 700, ls: -.3, color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Edit, message or cancel your own event.
class OrganiserPage extends StatefulWidget {
  const OrganiserPage({super.key, required this.event});

  final NearbyEvent event;

  @override
  State<OrganiserPage> createState() => _OrganiserPageState();
}

class _OrganiserPageState extends State<OrganiserPage> {
  NearbyEvent get _e => nearbyStore.eventById(widget.event.id) ?? widget.event;
  late final _title = TextEditingController(text: _e.title);
  late final _area = TextEditingController(text: _e.area);
  late final _address = TextEditingController(text: _e.address);
  late final _limit = TextEditingController(text: '${_e.limit}');
  final _message = TextEditingController();
  late DateTime _at = _e.at;
  List<EventPerson> _people = const [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadPeople();
  }

  /// The names are extra here; the count above them is always right.
  Future<void> _loadPeople() async {
    try {
      final people = await eventData.people(widget.event.id);
      if (mounted) setState(() => _people = people);
    } on Failure {
      return;
    }
  }

  @override
  void dispose() {
    for (final t in [_title, _area, _address, _limit, _message]) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: nearbyStore,
      builder: (context, _) => SubPage(
        title: l10n.organiserTools,
        children: [
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NName(_e.title),
                NMeta(
                  '${l10n.goingCount(_e.going)} · ${l10n.limitOf(_e.limit)} · ${l10n.dayTime(_e.at)}',
                ),
              ],
            ),
          ),
          NField(label: l10n.eventTitle, controller: _title, maxLength: 80),
          NFormRow(
            label: l10n.when,
            child: NPickField(
              value: l10n.dayTime(_at),
              placeholder: l10n.dateTimePlaceholder,
              icon: NIcons.cal,
              onTap: () async {
                final at = await pickDayTime(context, initial: _at);
                if (at != null) setState(() => _at = at);
              },
            ),
          ),
          NField(label: l10n.location, controller: _area, maxLength: 120),
          NField(
            label: l10n.exactAddressOptional,
            help: l10n.addressAfterRsvp,
            controller: _address,
            maxLength: 200,
          ),
          NField(
            label: l10n.placesLimit(_e.going),
            controller: _limit,
            keyboardType: TextInputType.number,
          ),
          NButton(
            label: l10n.saveEvent,
            busy: _busy,
            onPressed: _e.cancelled ? null : _save,
          ),
          const SizedBox(height: 26),
          NName(l10n.attendeesCount(_e.going)),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: NAvatarStack(_people, overlap: 6),
          ),
          const SizedBox(height: 8),
          NMeta(_people.map((p) => p.name).join(', ')),
          const SizedBox(height: 14),
          NField(
            label: l10n.messageAttendees,
            hint: l10n.messageAttendeesHint,
            help: l10n.messageAttendeesHelp,
            controller: _message,
            maxLength: 300,
            multiline: true,
          ),
          NButton.ghost(
            label: l10n.postToDiscussion,
            onPressed: _busy ? null : _send,
          ),
          const SizedBox(height: 14),
          NButton.danger(
            label: l10n.cancelEvent,
            onPressed: _e.cancelled || _busy ? null : _cancel,
          ),
        ],
      ),
    );
  }

  Future<bool> _do(Future<void> Function() change, String done) async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    var said = done;
    var ok = true;
    try {
      await change();
      await reload(() => nearbyStore.syncEvent(_e.id));
    } on Failure catch (f) {
      ok = false;
      said = l10n.failure(f);
    }
    if (!mounted) return ok;
    setState(() => _busy = false);
    toast(context, said);
    return ok;
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final limit = int.tryParse(_limit.text.trim()) ?? 0;
    final title = _title.text.clean, area = _area.text.clean;
    // The same rules as when creating it; the server checks them again.
    final missing = [
      if (title.isEmpty) l10n.needTitle,
      if (!_at.isAfter(DateTime.now())) l10n.needStartTime,
      if (area.isEmpty) l10n.needLocation,
      if (limit < 2 || limit > 1000) l10n.needLimit,
    ];
    if (missing.isNotEmpty) {
      return toast(context, l10n.toSaveAdd(missing.join(', ')));
    }
    if (limit < _e.going) {
      return toast(context, l10n.placesLimit(_e.going));
    }
    await _do(
      () => eventData.edit(
        _e.id,
        title: title,
        area: area,
        address: _address.text.clean,
        at: _at,
        limit: limit,
      ),
      l10n.eventUpdated,
    );
  }

  final _retryId = RetryId();

  Future<void> _send() async {
    final l10n = context.l10n;
    final text = _message.text.clean;
    if (text.isEmpty) return toast(context, l10n.writeMessageFirst);
    if (await _do(
      () =>
          eventData.addComment(_e.id, store.shownName, text, _retryId.of(text)),
      l10n.postedToDiscussion,
    )) {
      _retryId.done();
      _message.clear();
    }
  }

  Future<void> _cancel() async {
    final l10n = context.l10n;
    final yes = await confirmSheet(
      context,
      title: l10n.cancelEventQuestion,
      note: l10n.cancelEventNote,
      confirm: l10n.cancelEvent,
      cancel: l10n.keepEvent,
    );
    if (!yes || !mounted) return;
    await _do(() => eventData.cancel(_e.id), l10n.eventCancelledToast);
  }
}

/// Queue for a full event.
class WaitlistPage extends StatefulWidget {
  const WaitlistPage({super.key, required this.event});

  final NearbyEvent event;

  @override
  State<WaitlistPage> createState() => _WaitlistPageState();
}

class _WaitlistPageState extends State<WaitlistPage> {
  bool _busy = false;

  Future<void> _toggle(NearbyEvent e) async {
    setState(() => _busy = true);
    await changeRsvp(context, e);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nearbyStore,
      builder: (context, _) {
        final l10n = context.l10n;
        final e = nearbyStore.eventById(widget.event.id) ?? widget.event;
        final toggle = _busy ? null : () => _toggle(e);
        return SubPage(
          title: l10n.waitlist,
          footer: [
            if (e.place == 0)
              NButton(
                label: e.full ? l10n.joinWaitlist : l10n.rsvpGoing,
                onPressed: toggle,
              )
            else
              NButton.ghost(
                label: e.waiting ? l10n.leaveWaitlist : l10n.cancelRsvp,
                onPressed: toggle,
              ),
          ],
          children: [
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NName(e.title),
                  NMeta(l10n.placesTaken(e.going, e.limit)),
                ],
              ),
            ),
            if (e.waiting)
              NAlert(l10n.waitlistPosition(e.place - e.limit))
            else if (e.joined)
              NAlert(l10n.rsvpJoined)
            else if (e.full)
              NBody(l10n.eventFullNote),
          ],
        );
      },
    );
  }
}

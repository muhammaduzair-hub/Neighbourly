import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/scenes.dart';
import '../../../core/widgets/sheets.dart';

/// Joins or leaves [event]; a full event leads to its waitlist.
void toggleRsvp(BuildContext context, MockEvent event, {String? joined}) {
  if (!store.toggleRsvp(event)) {
    openPage<void>(context, WaitlistPage(event: event));
    return;
  }
  toast(
    context,
    event.rsvp ? joined ?? context.l10n.rsvpJoined : context.l10n.rsvpCancelled,
  );
}

class EventPage extends StatelessWidget {
  const EventPage({super.key, required this.event});

  final MockEvent event;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final e = event;
        final c = context.colors;
        final spots = e.limit - e.going;
        return SubPage(
          title: context.l10n.event,
          titleSize: 18,
          trailing: NIconButton(
            icon: NIcons.share,
            tooltip: context.l10n.shareEvent,
            onPressed: () => showShareSheet(context),
          ),
          footer: [
            if (e.cancelled)
              NButton.ghost(label: context.l10n.eventCancelled, onPressed: null)
            else if (e.rsvp)
              NButton.danger(
                label: context.l10n.cancelRsvp,
                onPressed: () => toggleRsvp(context, e),
              )
            else if (e.full)
              NButton.ghost(
                label: e.waitlisted
                    ? context.l10n.viewWaitlist
                    : context.l10n.joinWaitlist,
                onPressed: () => toggleRsvp(context, e),
              )
            else
              NButton(
                label: context.l10n.rsvpGoing,
                onPressed: () => toggleRsvp(context, e),
              ),
          ],
          children: [
            _Cover(event: e),
            const SizedBox(height: 14),
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NIconLine(NIcons.cal, e.when, strong: true),
                  const SizedBox(height: 4),
                  NIconLine(NIcons.pin, e.where),
                  const SizedBox(height: 4),
                  NMeta(context.l10n.hostedBy(e.host)),
                  NHint(context.l10n.addressAfterRsvp, top: 8),
                ],
              ),
            ),
            NBody(e.desc),
            const SizedBox(height: 12),
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      NName(context.l10n.goingCount(e.going)),
                      Flexible(
                        child: NMeta(
                          '${e.full ? context.l10n.full : context.l10n.spotsLeft(spots)} · ${context.l10n.limitOf(e.limit)}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    label: context.l10n.placesFilled,
                    value: context.l10n.placesOf(e.going, e.limit),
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
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 10,
                    children: [
                      NAvatarStack(e.people),
                      Flexible(child: NMeta(context.l10n.participantsVisible)),
                    ],
                  ),
                ],
              ),
            ),
            NCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: NSwitchRow(
                label: context.l10n.remindMe,
                value: e.reminder,
                divider: false,
                vertical: 0,
                onChanged: (v) {
                  store.update(() => e.reminder = v);
                  toast(
                    context,
                    v ? context.l10n.reminderSet : context.l10n.reminderOff,
                  );
                },
              ),
            ),
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NName(context.l10n.discussion),
                  const SizedBox(height: 6),
                  if (e.comments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: NMeta(context.l10n.noQuestionsYet),
                    ),
                  for (final x in e.comments)
                    NComment(who: x.who, text: x.text),
                  const SizedBox(height: 10),
                  NInlineInput(
                    hint: context.l10n.askQuestion,
                    button: context.l10n.postAction,
                    maxLength: 200,
                    onSend: (v) => store.update(
                      () => e.comments.add(Comment(store.name, v)),
                    ),
                  ),
                ],
              ),
            ),
            if (e.cancelled) NAlert(context.l10n.eventIsCancelled, warn: true),
            if (e.mine)
              NButton.ghost(
                label: context.l10n.organiserTools,
                onPressed: () => openPage(context, OrganiserPage(event: e)),
              ),
          ],
        );
      },
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.event});

  final MockEvent event;

  static final _food = RegExp('dinner|potluck|food|bbq', caseSensitive: false);

  @override
  Widget build(BuildContext context) => NPicture(
    scene: _food.hasMatch(event.title) ? NScenes.dinner : NScenes.river,
    height: 230,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [.3, 1],
          colors: [Colors.transparent, Color.fromRGBO(0, 0, 0, .72)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            NPill(
              context.l10n.visibilityOption(event.visibility),
              fill: const Color.fromRGBO(255, 255, 255, .92),
              color: const Color(0xFF111111),
            ),
            Text(
              event.title,
              style: figtree(22, w: 700, ls: -.3, color: Colors.white),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Edit, message or cancel your own event.
class OrganiserPage extends StatefulWidget {
  const OrganiserPage({super.key, required this.event});

  final MockEvent event;

  @override
  State<OrganiserPage> createState() => _OrganiserPageState();
}

class _OrganiserPageState extends State<OrganiserPage> {
  MockEvent get _e => widget.event;
  late final _title = TextEditingController(text: _e.title);
  late final _when = TextEditingController(text: _e.when);
  late final _limit = TextEditingController(text: '${_e.limit}');
  final _message = TextEditingController();

  @override
  void dispose() {
    for (final t in [_title, _when, _limit, _message]) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SubPage(
        title: context.l10n.organiserTools,
        children: [
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NName(_e.title),
                NMeta(
                  '${context.l10n.goingCount(_e.going)} · ${context.l10n.limitOf(_e.limit)} · ${_e.when}',
                ),
              ],
            ),
          ),
          NField(
            label: context.l10n.eventTitle,
            controller: _title,
            maxLength: 80,
          ),
          NField(label: context.l10n.when, controller: _when, maxLength: 40),
          NField(
            label: context.l10n.placesLimit(_e.going),
            controller: _limit,
            keyboardType: TextInputType.number,
          ),
          NButton(label: context.l10n.saveEvent, onPressed: _save),
          const SizedBox(height: 26),
          NName(context.l10n.attendeesCount(_e.going)),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: NAvatarStack(_e.people, overlap: 6),
          ),
          const SizedBox(height: 14),
          NField(
            label: context.l10n.messageAttendees,
            hint: context.l10n.messageAttendeesHint,
            controller: _message,
            maxLength: 300,
            multiline: true,
          ),
          NButton.ghost(label: context.l10n.sendToAttendees, onPressed: _send),
          const SizedBox(height: 14),
          NButton.danger(
            label: context.l10n.cancelEvent,
            onPressed: _e.cancelled ? null : _cancel,
          ),
        ],
      ),
    );
  }

  void _save() {
    String or(TextEditingController t, String old) =>
        t.text.trim().isEmpty ? old : t.text.trim();
    store.update(() {
      _e.title = or(_title, _e.title);
      _e.when = or(_when, _e.when);
      final limit = int.tryParse(_limit.text.trim()) ?? _e.limit;
      _e.limit = limit < _e.going ? _e.going : limit;
      _limit.text = '${_e.limit}';
    });
    toast(context, context.l10n.eventUpdated);
  }

  void _send() {
    if (_message.text.trim().isEmpty) {
      toast(context, context.l10n.writeMessageFirst);
      return;
    }
    _message.clear();
    toast(context, context.l10n.sentToAttendees(_e.going));
  }

  Future<void> _cancel() async {
    final yes = await confirmSheet(
      context,
      title: context.l10n.cancelEventQuestion,
      note: context.l10n.cancelEventNote,
      confirm: context.l10n.cancelEvent,
      cancel: context.l10n.keepEvent,
    );
    if (!yes) return;
    store.update(() => _e.cancelled = true);
    if (mounted) toast(context, context.l10n.eventCancelledToast);
  }
}

/// Queue for a full event.
class WaitlistPage extends StatelessWidget {
  const WaitlistPage({super.key, required this.event});

  final MockEvent event;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final on = event.waitlisted;
        void toggle() {
          store.update(() => event.waitlisted = !on);
          toast(
            context,
            on ? context.l10n.leftWaitlist : context.l10n.joinedWaitlist,
          );
        }

        return SubPage(
          title: context.l10n.waitlist,
          footer: [
            on
                ? NButton.ghost(
                    label: context.l10n.leaveWaitlist,
                    onPressed: toggle,
                  )
                : NButton(label: context.l10n.joinWaitlist, onPressed: toggle),
          ],
          children: [
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NName(event.title),
                  NMeta(context.l10n.placesTaken(event.limit, event.limit)),
                ],
              ),
            ),
            if (on)
              NAlert(context.l10n.waitlistPosition(3))
            else
              NBody(context.l10n.eventFullNote),
          ],
        );
      },
    );
  }
}

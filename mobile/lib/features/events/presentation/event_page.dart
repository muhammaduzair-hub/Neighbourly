import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/scenes.dart';
import '../../../core/widgets/sheets.dart';

/// Joins or leaves [event]; a full event leads to its waitlist.
void toggleRsvp(
  BuildContext context,
  MockEvent event, {
  String joined = 'You are going. We will remind you 1 hour before.',
}) {
  if (!store.toggleRsvp(event)) {
    openPage<void>(context, WaitlistPage(event: event));
    return;
  }
  toast(context, event.rsvp ? joined : 'RSVP cancelled.');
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
          title: 'Event',
          titleSize: 18,
          trailing: NIconButton(
            icon: NIcons.share,
            tooltip: 'Share event',
            onPressed: () => showShareSheet(context),
          ),
          footer: [
            if (e.cancelled)
              const NButton.ghost(label: 'Event cancelled', onPressed: null)
            else if (e.rsvp)
              NButton.danger(
                label: 'Cancel RSVP',
                onPressed: () => toggleRsvp(context, e),
              )
            else if (e.full)
              NButton.ghost(
                label: e.waitlisted ? 'View waitlist' : 'Join waitlist',
                onPressed: () => toggleRsvp(context, e),
              )
            else
              NButton(
                label: 'RSVP · I’m going',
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
                  NMeta('Hosted by ${e.host}'),
                  const NHint(
                    'Exact address is shared only with people who RSVP.',
                    top: 8,
                  ),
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
                      NName('${e.going} going'),
                      NMeta(
                        '${e.full ? 'Full' : '$spots spots left'} · limit ${e.limit}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    label: 'Places filled',
                    value: '${e.going} of ${e.limit}',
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
                      const Flexible(
                        child: NMeta('Participant list visible to members'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            NCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: NSwitchRow(
                label: 'Remind me 1 hour before',
                value: e.reminder,
                divider: false,
                vertical: 0,
                onChanged: (v) {
                  store.update(() => e.reminder = v);
                  toast(
                    context,
                    v ? 'Reminder set for 1 hour before.' : 'Reminder off.',
                  );
                },
              ),
            ),
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const NName('Discussion'),
                  const SizedBox(height: 6),
                  if (e.comments.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 13),
                      child: NMeta('No questions yet. Ask the first one.'),
                    ),
                  for (final x in e.comments)
                    NComment(who: x.who, text: x.text),
                  const SizedBox(height: 10),
                  NInlineInput(
                    hint: 'Ask a question',
                    button: 'Post',
                    maxLength: 200,
                    onSend: (v) => store.update(
                      () => e.comments.add(Comment(store.name, v)),
                    ),
                  ),
                ],
              ),
            ),
            if (e.cancelled)
              const NAlert(
                'This event is cancelled. Attendees have been told.',
                warn: true,
              ),
            if (e.mine)
              NButton.ghost(
                label: 'Organiser tools',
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
              event.visibility,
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
        title: 'Organiser tools',
        children: [
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NName(_e.title),
                NMeta('${_e.going} going · limit ${_e.limit} · ${_e.when}'),
              ],
            ),
          ),
          NField(label: 'Event title', controller: _title, maxLength: 80),
          NField(label: 'When', controller: _when, maxLength: 40),
          NField(
            label: 'Places limit (not below ${_e.going})',
            controller: _limit,
            keyboardType: TextInputType.number,
          ),
          NButton(label: 'Save event', onPressed: _save),
          const SizedBox(height: 26),
          NName('Attendees (${_e.going})'),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: NAvatarStack(_e.people, overlap: 6),
          ),
          const SizedBox(height: 14),
          NField(
            label: 'Message attendees',
            hint: 'e.g. Meet at the café gate, not the main gate.',
            controller: _message,
            maxLength: 300,
            multiline: true,
          ),
          NButton.ghost(label: 'Send to attendees', onPressed: _send),
          const SizedBox(height: 14),
          NButton.danger(
            label: 'Cancel event',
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
    toast(context, 'Event updated. Attendees are told about changes.');
  }

  void _send() {
    if (_message.text.trim().isEmpty) {
      toast(context, 'Write a message first.');
      return;
    }
    _message.clear();
    toast(context, 'Sent to ${_e.going} attendees.');
  }

  Future<void> _cancel() async {
    final yes = await confirmSheet(
      context,
      title: 'Cancel this event?',
      note: 'Attendees are notified. The event stays visible as cancelled.',
      confirm: 'Cancel event',
      cancel: 'Keep event',
    );
    if (!yes) return;
    store.update(() => _e.cancelled = true);
    if (mounted) toast(context, 'Event cancelled. Attendees have been told.');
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
            on
                ? 'Left the waitlist.'
                : 'You are on the waitlist. We will tell you if a place opens.',
          );
        }

        return SubPage(
          title: 'Waitlist',
          footer: [
            on
                ? NButton.ghost(label: 'Leave waitlist', onPressed: toggle)
                : NButton(label: 'Join waitlist', onPressed: toggle),
          ],
          children: [
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NName(event.title),
                  NMeta('${event.limit} of ${event.limit} places taken'),
                ],
              ),
            ),
            if (on)
              const NAlert(
                'You are #3 on the waitlist. We will tell you by notification if a place opens. Nothing is charged.',
              )
            else
              const NBody(
                'This event is full. Join the waitlist and we will notify you if someone cancels.',
              ),
          ],
        );
      },
    );
  }
}

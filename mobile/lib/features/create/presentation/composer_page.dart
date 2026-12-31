import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../explore/presentation/service_page.dart';

enum ComposeType {
  post('New post'),
  help('Ask for help'),
  event('Create event'),
  listing('List a service');

  const ComposeType(this.title);
  final String title;
}

/// One form for posts, help requests, events and service listings. Lists what
/// is still missing until it can be published.
class ComposerPage extends StatefulWidget {
  const ComposerPage({super.key, required this.type, this.listing});

  final ComposeType type;

  /// Fills in the listing form when editing.
  final MockListing? listing;

  @override
  State<ComposerPage> createState() => _ComposerPageState();
}

class _ComposerPageState extends State<ComposerPage> {
  static const _postCats = [
    'Tools & DIY',
    'Moving help',
    'Plants & pets',
    'Recommendations',
    'Household help',
  ];
  static const _serviceCats = [
    'Electrician',
    'Plumber',
    'Home tutor',
    'Mechanic',
    'Home chef',
    'Cleaning',
    'Beautician',
    'Freelancer / design',
  ];

  late final _title = TextEditingController(text: widget.listing?.title);
  final _body = TextEditingController();
  final _place = TextEditingController();
  final _limit = TextEditingController();
  final _price = TextEditingController();
  final _radius = TextEditingController();
  late String? _cat = widget.listing?.cat;
  DateTime? _time;
  String _visibility = 'Public';
  String _pricing = 'Fixed price';

  List<TextEditingController> get _texts => [
    _title,
    _body,
    _place,
    _limit,
    _price,
    _radius,
  ];

  @override
  void initState() {
    super.initState();
    for (final t in _texts) {
      t.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final t in _texts) {
      t.dispose();
    }
    super.dispose();
  }

  static bool _empty(TextEditingController t) => t.text.trim().isEmpty;
  static num _number(TextEditingController t) =>
      num.tryParse(t.text.trim()) ?? 0;

  List<String> get _missing => switch (widget.type) {
    ComposeType.post => [if (_empty(_body)) 'text'],
    ComposeType.help => [
      if (_empty(_title)) 'title',
      if (_cat == null) 'category',
      if (_empty(_body)) 'description',
    ],
    ComposeType.event => [
      if (_empty(_title)) 'title',
      if (_time == null) 'start time',
      if (_empty(_place)) 'location',
      if (_number(_limit) < 2) 'limit (2 or more)',
      if (_empty(_body)) 'description',
    ],
    ComposeType.listing => [
      if (_empty(_title)) 'title',
      if (_cat == null) 'category',
      if (_pricing == 'Fixed price' && _number(_price) <= 0) 'price',
      if (_number(_radius) <= 0) 'service radius',
      if (_empty(_body)) 'what is included',
    ],
  };

  bool get _hasDraft =>
      _texts.any((t) => !_empty(t)) || _cat != null || _time != null;

  Future<void> _close() async {
    if (_hasDraft) {
      final discard = await showNSheet<bool>(
        context,
        title: 'Discard this draft?',
        builder: (context, _) => [
          const NSheetNote('Your text and choices will be lost.'),
          NOption(
            label: 'Keep editing',
            onTap: () => Navigator.of(context).pop(false),
          ),
          NOption(
            label: 'Discard draft',
            danger: true,
            last: true,
            onTap: () => Navigator.of(context).pop(true),
          ),
        ],
      );
      if (discard != true) return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  void _publish() {
    final title = _title.text.trim(), body = _body.text.trim();
    final id = DateTime.now().millisecondsSinceEpoch;
    final String done;
    switch (widget.type) {
      case ComposeType.post:
        store.update(
          () => store.posts.insert(
            0,
            MockPost(
              id: id,
              who: store.name,
              initials: store.initials,
              km: 0,
              when: 'now',
              text: body,
            ),
          ),
        );
        done = 'Posted to people within ${radiusKm.value} km.';
      case ComposeType.help:
        store.update(
          () => store.helps.insert(
            0,
            MockHelp(
              id: id,
              title: title,
              cat: _cat!,
              km: 0,
              when: 'now',
              who: store.name,
              initials: store.initials,
              desc: body,
              preferred: _time == null ? 'Any time' : eventTimeText(_time!),
              mine: true,
              responses: [],
            ),
          ),
        );
        done = 'Help request posted. Neighbours can respond.';
      case ComposeType.event:
        store.update(
          () => store.events.insert(
            0,
            MockEvent(
              title: title,
              when: eventTimeText(_time!),
              where: _place.text.trim(),
              km: 0,
              host: store.name,
              mine: true,
              going: 1,
              limit: _number(_limit).toInt(),
              visibility: _visibility,
              rsvp: true,
              reminder: true,
              desc: body,
              people: [store.initials],
              comments: [],
            ),
          ),
        );
        done = 'Event published. RSVPs are open.';
      case ComposeType.listing:
        done = 'Listing submitted for review.';
    }
    toast(context, done);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final missing = _missing;
    return PopScope(
      canPop: !_hasDraft,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _close();
      },
      child: SubPage(
        title: widget.type.title,
        closeIcon: true,
        onBack: _close,
        trailing: NButton(
          label: 'Publish',
          small: true,
          onPressed: missing.isEmpty ? _publish : null,
        ),
        children: [
          ...switch (widget.type) {
            ComposeType.post => _post(),
            ComposeType.help => _help(),
            ComposeType.event => _event(),
            ComposeType.listing => _listing(),
          },
          const NFormRow(
            label: 'Photos (optional, up to 4)',
            hint: 'Photos are compressed on your phone before upload.',
            child: NPhotoAdd(label: 'Add photo', icon: NIcons.plus),
          ),
          NNeed(
            missing.isEmpty
                ? 'Ready to publish.'
                : 'To publish, still add: ${missing.join(', ')}.',
            ok: missing.isEmpty,
            top: 0,
          ),
        ],
      ),
    );
  }

  Widget _titleField(String label, String hint) => NField(
    label: label,
    hint: hint,
    controller: _title,
    maxLength: 80,
    action: TextInputAction.next,
  );

  Widget _bodyField(String label, String hint) => NField(
    label: label,
    hint: hint,
    controller: _body,
    maxLength: 500,
    showCount: true,
    multiline: true,
  );

  Widget _numberField(
    String label,
    String hint,
    TextEditingController controller, [
    String? help,
  ]) => NField(
    label: label,
    hint: hint,
    help: help,
    controller: controller,
    keyboardType: TextInputType.number,
    action: TextInputAction.next,
  );

  Widget _category(List<String> options) => NFormRow(
    label: 'Category',
    child: NPickField(
      value: _cat,
      placeholder: 'Choose…',
      icon: NIcons.right,
      onTap: () async {
        final v = await pickSheet(context, title: 'Category', options: options);
        if (v != null) setState(() => _cat = v);
      },
    ),
  );

  Widget _timeField(String label, [String? hint]) => NFormRow(
    label: label,
    hint: hint,
    child: NPickField(
      value: _time == null
          ? null
          : '${dayText(_time!)}, ${TimeOfDay.fromDateTime(_time!).format(context)}',
      placeholder: 'dd/mm/yyyy, --:--',
      icon: NIcons.cal,
      onTap: () async {
        final day = await pickDay(context, initial: _time);
        if (day == null || !mounted) return;
        final time = await showTimePicker(
          context: context,
          initialTime: _time == null
              ? const TimeOfDay(hour: 10, minute: 0)
              : TimeOfDay.fromDateTime(_time!),
        );
        if (time == null) return;
        setState(
          () => _time = DateTime(
            day.year,
            day.month,
            day.day,
            time.hour,
            time.minute,
          ),
        );
      },
    ),
  );

  List<Widget> _post() => [
    NFormRow(
      label: 'Visible to',
      child: NBody('People within **${radiusKm.value} km** of you.'),
    ),
    _bodyField('What is happening?', 'Share an update, a tip or a photo'),
  ];

  List<Widget> _help() => [
    _titleField('Title', 'e.g. Borrow a drill this Saturday'),
    _category(_postCats),
    _bodyField(
      'What do you need?',
      'Describe the task, how long it takes and what you can offer',
    ),
    _timeField(
      'Preferred time (optional)',
      'Helpers see this as a suggestion, not a booking.',
    ),
  ];

  List<Widget> _event() => [
    _titleField('Event title', 'e.g. Sunday walking group'),
    _timeField('Starts'),
    NField(
      label: 'Location',
      hint: 'Venue or meeting point',
      help: 'Non-members see the area only. Exact address is shared with people who RSVP.',
      controller: _place,
      maxLength: 120,
      action: TextInputAction.next,
    ),
    _numberField('Participant limit', 'e.g. 20', _limit),
    NFormRow(
      label: 'Visibility',
      child: NSegPick(
        options: const ['Public', 'Members only'],
        selected: _visibility,
        onChanged: (v) => setState(() => _visibility = v),
      ),
    ),
    _bodyField('About this event', 'What happens, what to bring, who it suits'),
  ];

  List<Widget> _listing() => [
    _titleField(
      'Service title',
      'e.g. Fuse board check and minor electrical repairs',
    ),
    _category(_serviceCats),
    NFormRow(
      label: 'Pricing',
      child: NSegPick(
        options: const ['Fixed price', 'Quote on request'],
        selected: _pricing,
        onChanged: (v) => setState(() => _pricing = v),
      ),
    ),
    if (_pricing == 'Fixed price')
      _numberField(
        'Price (PKR)',
        'e.g. 2000',
        _price,
        'You can quote each job separately if the price varies.',
      ),
    _numberField(
      'Service radius (km)',
      'e.g. 5',
      _radius,
      'Customers within this distance of you can see and request this service.',
    ),
    _bodyField(
      'What is included?',
      'Scope, experience, what you need from the customer',
    ),
  ];
}

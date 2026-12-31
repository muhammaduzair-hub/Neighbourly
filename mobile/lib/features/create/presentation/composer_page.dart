import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../explore/presentation/service_page.dart';

enum ComposeType { post, help, event, listing }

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
    ComposeType.post => [if (_empty(_body)) context.l10n.needText],
    ComposeType.help => [
      if (_empty(_title)) context.l10n.needTitle,
      if (_cat == null) context.l10n.needCategory,
      if (_empty(_body)) context.l10n.needDescription,
    ],
    ComposeType.event => [
      if (_empty(_title)) context.l10n.needTitle,
      if (_time == null) context.l10n.needStartTime,
      if (_empty(_place)) context.l10n.needLocation,
      if (_number(_limit) < 2) context.l10n.needLimit,
      if (_empty(_body)) context.l10n.needDescription,
    ],
    ComposeType.listing => [
      if (_empty(_title)) context.l10n.needTitle,
      if (_cat == null) context.l10n.needCategory,
      if (_pricing == 'Fixed price' && _number(_price) <= 0)
        context.l10n.needPrice,
      if (_number(_radius) <= 0) context.l10n.needServiceRadius,
      if (_empty(_body)) context.l10n.needIncluded,
    ],
  };

  bool get _hasDraft =>
      _texts.any((t) => !_empty(t)) || _cat != null || _time != null;

  Future<void> _close() async {
    if (_hasDraft) {
      final discard = await showNSheet<bool>(
        context,
        title: context.l10n.discardDraftQuestion,
        builder: (context, _) => [
          NSheetNote(context.l10n.discardDraftNote),
          NOption(
            label: context.l10n.keepEditing,
            onTap: () => Navigator.of(context).pop(false),
          ),
          NOption(
            label: context.l10n.discardDraft,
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
              when: context.l10n.now,
              text: body,
            ),
          ),
        );
        done = context.l10n.postedWithin(radiusKm.value);
      case ComposeType.help:
        store.update(
          () => store.helps.insert(
            0,
            MockHelp(
              id: id,
              title: title,
              cat: _cat!,
              km: 0,
              when: context.l10n.now,
              who: store.name,
              initials: store.initials,
              desc: body,
              preferred: _time == null
                  ? context.l10n.anyTime
                  : context.l10n.eventTime(_time!),
              mine: true,
              responses: [],
            ),
          ),
        );
        done = context.l10n.helpPosted;
      case ComposeType.event:
        store.update(
          () => store.events.insert(
            0,
            MockEvent(
              title: title,
              when: context.l10n.eventTime(_time!),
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
        done = context.l10n.eventPublished;
      case ComposeType.listing:
        done = context.l10n.listingSubmitted;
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
        title: switch (widget.type) {
          ComposeType.post => context.l10n.newPost,
          ComposeType.help => context.l10n.askForHelp,
          ComposeType.event => context.l10n.createEvent,
          ComposeType.listing => context.l10n.listService,
        },
        closeIcon: true,
        onBack: _close,
        trailing: NButton(
          label: context.l10n.publish,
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
          NFormRow(
            label: context.l10n.photosOptional,
            hint: context.l10n.photosHint,
            child: NPhotoAdd(label: context.l10n.addPhoto, icon: NIcons.plus),
          ),
          NNeed(
            missing.isEmpty
                ? context.l10n.readyToPublish
                : context.l10n.toPublishAdd(missing.join(', ')),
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
    label: context.l10n.category,
    child: NPickField(
      value: _cat == null ? null : context.l10n.categoryName(_cat!),
      placeholder: context.l10n.choose,
      icon: NIcons.right,
      onTap: () async {
        final v = await pickSheet(
          context,
          title: context.l10n.category,
          options: options,
          labelOf: context.l10n.categoryName,
        );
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
          : '${context.l10n.dayText(_time!)}, ${TimeOfDay.fromDateTime(_time!).format(context)}',
      placeholder: context.l10n.dateTimePlaceholder,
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
      label: context.l10n.visibleTo,
      child: NBody(context.l10n.peopleWithin(radiusKm.value)),
    ),
    _bodyField(context.l10n.whatIsHappening, context.l10n.whatIsHappeningHint),
  ];

  List<Widget> _help() => [
    _titleField(context.l10n.titleLabel, context.l10n.helpTitleHint),
    _category(_postCats),
    _bodyField(context.l10n.whatDoYouNeed, context.l10n.whatDoYouNeedHint),
    _timeField(
      context.l10n.preferredTimeOptional,
      context.l10n.preferredTimeHint,
    ),
  ];

  List<Widget> _event() => [
    _titleField(context.l10n.eventTitle, context.l10n.eventTitleHint),
    _timeField(context.l10n.starts),
    NField(
      label: context.l10n.location,
      hint: context.l10n.locationHint,
      help: context.l10n.locationHelp,
      controller: _place,
      maxLength: 120,
      action: TextInputAction.next,
    ),
    _numberField(context.l10n.participantLimit, context.l10n.limitHint, _limit),
    NFormRow(
      label: context.l10n.visibility,
      child: NSegPick(
        options: const ['Public', 'Members only'],
        labelOf: context.l10n.visibilityOption,
        selected: _visibility,
        onChanged: (v) => setState(() => _visibility = v),
      ),
    ),
    _bodyField(context.l10n.aboutEvent, context.l10n.aboutEventHint),
  ];

  List<Widget> _listing() => [
    _titleField(context.l10n.serviceTitle, context.l10n.serviceTitleHint),
    _category(_serviceCats),
    NFormRow(
      label: context.l10n.pricing,
      child: NSegPick(
        options: const ['Fixed price', 'Quote on request'],
        labelOf: context.l10n.priceOption,
        selected: _pricing,
        onChanged: (v) => setState(() => _pricing = v),
      ),
    ),
    if (_pricing == 'Fixed price')
      _numberField(
        context.l10n.pricePkr,
        context.l10n.priceHint,
        _price,
        context.l10n.priceHelp,
      ),
    _numberField(
      context.l10n.serviceRadiusKm,
      context.l10n.serviceRadiusHint,
      _radius,
      context.l10n.serviceRadiusHelp,
    ),
    _bodyField(context.l10n.whatIsIncluded, context.l10n.whatIsIncludedHint),
  ];
}

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/data/text.dart';
import '../../../core/data/once.dart';
import '../../../core/data/failure.dart';
import '../../../core/data/photos.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../events/data/event_repository.dart';
import '../../explore/data/help_repository.dart';
import '../../explore/data/service_repository.dart';
import '../../explore/nearby_store.dart';
import '../../explore/presentation/service_page.dart';
import '../../feed/data/feed_repository.dart';
import '../../feed/feed_store.dart';
import '../../orders/presentation/order_page.dart' show wholeRupees;

enum ComposeType { post, help, event, listing }

/// One form for posts, help requests, events and service listings. Lists what
/// is still missing until it can be published.
class ComposerPage extends StatefulWidget {
  const ComposerPage({super.key, required this.type, this.service, this.post});

  final ComposeType type;

  /// The own service to edit.
  final Service? service;

  /// The own post to edit.
  final Post? post;

  @override
  State<ComposerPage> createState() => _ComposerPageState();
}

class _ComposerPageState extends State<ComposerPage> {
  /// Something published is changed; its photos stay as they are.
  bool get _editing => widget.post != null || widget.service != null;

  late final _title = TextEditingController(text: widget.service?.title);
  late final _body = TextEditingController(
    text: widget.post?.text ?? widget.service?.text,
  );
  final _place = TextEditingController();
  final _address = TextEditingController();
  final _limit = TextEditingController();
  late final _price = TextEditingController(
    text: widget.service?.price?.toString(),
  );
  late final _radius = TextEditingController(
    text: widget.service?.radiusKm.toString(),
  );
  late String? _cat = widget.service?.category;
  DateTime? _time;
  bool _busy = false;
  final _retry = RetryId();
  bool _picking = false;

  /// The photos, each with its path once it is uploaded. Trying again only
  /// sends the rest.
  final _photos = <Uint8List, String?>{};
  int get _maxPhotos => widget.type == ComposeType.event ? 1 : 4;
  late String _pricing = widget.service != null && widget.service!.price == null
      ? 'Quote on request'
      : 'Fixed price';

  List<TextEditingController> get _texts => [
    _title,
    _body,
    _place,
    _address,
    _limit,
    _price,
    _radius,
  ];

  @override
  void initState() {
    super.initState();
    _opened = _draft;
    for (final t in _texts) {
      t.addListener(_changed);
    }
    store.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    store.removeListener(_changed);
    for (final t in _texts) {
      t.dispose();
    }
    super.dispose();
  }

  static bool _empty(TextEditingController t) => t.text.clean.isEmpty;

  /// 0 when it is not a whole number.
  static int _number(TextEditingController t) =>
      int.tryParse(t.text.trim()) ?? 0;

  int get _radiusKm => _number(_radius);

  List<String> get _missing => switch (widget.type) {
    ComposeType.post => [
      if (_empty(_body)) context.l10n.needText,
      if (!store.hasArea) context.l10n.needArea,
    ],
    ComposeType.help => [
      if (_empty(_title)) context.l10n.needTitle,
      if (_cat == null) context.l10n.needCategory,
      if (_empty(_body)) context.l10n.needDescription,
      if (!(_time?.isAfter(DateTime.now()) ?? true))
        context.l10n.needPreferredTime,
      if (!store.hasArea) context.l10n.needArea,
    ],
    ComposeType.event => [
      if (_empty(_title)) context.l10n.needTitle,
      if (!(_time?.isAfter(DateTime.now()) ?? false))
        context.l10n.needStartTime,
      if (_empty(_place)) context.l10n.needLocation,
      if (_number(_limit) < 2 || _number(_limit) > 1000) context.l10n.needLimit,
      if (_empty(_body)) context.l10n.needDescription,
      if (!store.hasArea) context.l10n.needArea,
    ],
    ComposeType.listing => [
      if (_empty(_title)) context.l10n.needTitle,
      if (_cat == null) context.l10n.needCategory,
      if (_pricing == 'Fixed price' && wholeRupees(_price.text) == 0)
        context.l10n.needPrice,
      if (_radiusKm < 1 || _radiusKm > 20) context.l10n.needServiceRadius,
      if (_empty(_body)) context.l10n.needIncluded,
      if (!store.hasArea) context.l10n.needArea,
    ],
  };

  /// What leaving would lose.
  String get _draft => [
    for (final t in _texts) t.text.clean,
    _cat,
    _time,
    if (_editing) _pricing,
    _photos.length,
  ].toString();
  late final String _opened;
  bool get _hasDraft => _draft != _opened;

  Future<void> _close() async {
    // It may be published already, so there is nothing left to discard.
    if (_busy) return toast(context, context.l10n.stillSending);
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

  Future<void> _addPhotos() async {
    setState(() => _picking = true);
    try {
      final chosen = await pickPhotos(_maxPhotos - _photos.length);
      _photos.addAll({for (final p in chosen) p: null});
    } on UnreadablePhoto {
      if (mounted) toast(context, context.l10n.photoNotRead);
    }
    if (mounted) setState(() => _picking = false);
  }

  /// Stays open with everything in it when it fails.
  Future<void> _send() async {
    final l10n = context.l10n;
    final title = _title.text.clean, body = _body.text.clean;
    final old = widget.post;
    setState(() => _busy = true);
    String done;
    try {
      for (final p in _photos.keys) {
        _photos[p] ??= await photos.upload(p);
      }
      final media = [for (final path in _photos.values) path!];
      final key = _retry.of(
        [
          for (final t in _texts) t.text,
          _cat,
          _time,
          _pricing,
          _radiusKm,
          media,
        ].toString(),
      );
      switch (widget.type) {
        case ComposeType.post when old != null:
          await feedStore.edit(old, body);
          done = l10n.postSaved;
        case ComposeType.post:
          await feedStore.publish(store.shownName, body, media, key);
          done = l10n.postedWithin(radiusKm.value);
        case ComposeType.help:
          final id = await helpData.ask(
            title: title,
            category: _cat!,
            text: body,
            preferred: _time,
            media: media,
            key: key,
          );
          _show(nearbyStore.syncHelp(id));
          done = l10n.helpPosted;
        case ComposeType.event:
          final id = await eventData.create(
            title: title,
            text: body,
            area: _place.text.clean,
            address: _address.text.clean,
            at: _time!,
            limit: _number(_limit),
            cover: media.firstOrNull,
            key: key,
          );
          _show(nearbyStore.syncEvent(id));
          done = l10n.eventPublished;
        case ComposeType.listing:
          final service = widget.service;
          await serviceData.save(
            id: service?.id,
            title: title,
            category: _cat!,
            text: body,
            price: _pricing == 'Fixed price' ? wholeRupees(_price.text) : null,
            radiusKm: _radiusKm,
            media: media,
            key: key,
          );
          _show(nearbyStore.syncServices());
          done = service == null ? l10n.listingSubmitted : l10n.serviceSaved;
      }
    } on Failure catch (f) {
      if (!mounted) return;
      setState(() => _busy = false);
      toast(context, l10n.failure(f));
      return;
    }
    if (!mounted) return;
    toast(context, done);
    Navigator.of(context).pop();
  }

  /// It is published by now. If it cannot be shown yet, the next refresh does;
  /// an error here would only make people publish it twice.
  void _show(Future<void> sync) => unawaited(
    sync.then<void>((_) {}).catchError((_) {}, test: (e) => e is Failure),
  );

  @override
  Widget build(BuildContext context) {
    final missing = _missing;
    return PopScope(
      canPop: !_hasDraft && !_busy,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _close();
      },
      child: SubPage(
        title: switch (widget.type) {
          ComposeType.post =>
            widget.post == null ? context.l10n.newPost : context.l10n.editPost,
          ComposeType.help => context.l10n.askForHelp,
          ComposeType.event => context.l10n.createEvent,
          ComposeType.listing => context.l10n.listService,
        },
        closeIcon: true,
        onBack: _close,
        trailing: NButton(
          label: _editing ? context.l10n.save : context.l10n.publish,
          small: true,
          busy: _busy,
          onPressed: missing.isEmpty && !_picking ? _send : null,
        ),
        children: [
          ...switch (widget.type) {
            ComposeType.post => _post(),
            ComposeType.help => _help(),
            ComposeType.event => _event(),
            ComposeType.listing => _listing(),
          },
          if (!_editing)
            NFormRow(
              label: widget.type == ComposeType.event
                  ? context.l10n.coverOptional
                  : context.l10n.photosOptional,
              hint: context.l10n.photosHint,
              child: _photoPicker(),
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

  Widget _photoPicker() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      if (_photos.isNotEmpty)
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final p in _photos.keys)
              SizedBox.square(
                dimension: 104,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        p,
                        fit: BoxFit.cover,
                        cacheWidth: 312,
                      ),
                    ),
                    if (!_busy)
                      Align(
                        alignment: Alignment.topRight,
                        child: IconButton(
                          tooltip: context.l10n.removePhoto,
                          icon: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(4),
                              child: NIcon(
                                NIcons.x,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          onPressed: () => setState(() => _photos.remove(p)),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      if (_photos.length < _maxPhotos)
        NPhotoAdd(
          label: context.l10n.addPhoto,
          icon: NIcons.plus,
          busy: _picking,
          onTap: _busy ? () {} : _addPhotos,
        ),
    ],
  );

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
      value: _time == null ? null : context.l10n.dayTime(_time!),
      placeholder: context.l10n.dateTimePlaceholder,
      icon: NIcons.cal,
      onTap: () async {
        final at = await pickDayTime(context, initial: _time);
        if (at != null) setState(() => _time = at);
      },
    ),
  );

  List<Widget> _post() => [
    NFormRow(
      label: context.l10n.visibleTo,
      child: NBody(context.l10n.peopleWithin(radiusKm.value)),
    ),
    _bodyField(context.l10n.whatIsHappening, context.l10n.whatIsHappeningHint),
    ..._areaNeeded(),
  ];

  List<Widget> _areaNeeded() => [
    if (!store.hasArea) ...[
      NMeta(context.l10n.areaNeeded),
      const SizedBox(height: 10),
      NButton.ghost(
        label: context.l10n.shareArea,
        onPressed: () => shareArea(context),
      ),
      const SizedBox(height: 14),
    ],
  ];

  List<Widget> _help() => [
    _titleField(context.l10n.titleLabel, context.l10n.helpTitleHint),
    _category(helpCategories),
    _bodyField(context.l10n.whatDoYouNeed, context.l10n.whatDoYouNeedHint),
    _timeField(
      context.l10n.preferredTimeOptional,
      context.l10n.preferredTimeHint,
    ),
    ..._areaNeeded(),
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
    NField(
      label: context.l10n.exactAddressOptional,
      help: context.l10n.addressAfterRsvp,
      controller: _address,
      maxLength: 200,
      action: TextInputAction.next,
    ),
    _numberField(context.l10n.participantLimit, context.l10n.limitHint, _limit),
    _bodyField(context.l10n.aboutEvent, context.l10n.aboutEventHint),
    ..._areaNeeded(),
  ];

  List<Widget> _listing() => [
    _titleField(context.l10n.serviceTitle, context.l10n.serviceTitleHint),
    _category(serviceCategories),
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
    ..._areaNeeded(),
  ];
}

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../features/feed/data/feed_repository.dart';
import '../data/area.dart';
import '../data/failure.dart';
import '../data/photos.dart';
import '../state/app_state.dart';
import '../state/session.dart';
import 'app_widgets.dart';
import 'page_shell.dart';

/// Frosted bottom sheet with a handle and a title. [builder] gets a `setState`
/// for controls inside the sheet; pop the context to close it.
Future<T?> showNSheet<T>(
  BuildContext context, {
  required String title,
  required List<Widget> Function(BuildContext context, StateSetter setState)
  builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    elevation: 0,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.scrim,
    constraints: const BoxConstraints(maxWidth: 640),
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 380),
      curve: Cubic(.2, .8, .2, 1),
    ),
    builder: (_) => StatefulBuilder(
      builder: (context, setState) {
        final c = context.colors;
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            child: BackdropFilter(
              filter: frost(34, 1.6),
              child: CustomPaint(
                foregroundPainter: _SheetEdge(c.line),
                child: ColoredBox(
                  color: c.solid.withValues(alpha: .8),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      11,
                      20,
                      bottomInset(context, 20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 5,
                            decoration: BoxDecoration(
                              color: c.field,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(title, style: figtree(18, w: 700, color: c.text)),
                        const SizedBox(height: 10),
                        ...builder(context, setState),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// 1 px lit rim that follows the rounded top edge and fades down the corners,
/// the way a browser draws a top-only border on rounded corners.
class _SheetEdge extends CustomPainter {
  const _SheetEdge(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const r = Radius.circular(30);
    final outer = RRect.fromRectAndCorners(
      Offset.zero & size,
      topLeft: r,
      topRight: r,
    );
    final inner = RRect.fromRectAndCorners(
      Rect.fromLTRB(0, 1, size.width, size.height),
      topLeft: const Radius.elliptical(30, 29),
      topRight: const Radius.elliptical(30, 29),
    );
    canvas.drawDRRect(outer, inner, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SheetEdge old) => old.color != color;
}

/// Row in a sheet or on Profile: icon, label, optional trailing text.
class NOption extends StatelessWidget {
  const NOption({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.meta,
    this.danger = false,
    this.last = false,
    this.solidLine = false,
  });

  final NIcons? icon;
  final String label;
  final String? meta;
  final VoidCallback onTap;
  final bool danger;
  final bool last;

  /// Profile rows use a 1 px glass line instead of the hairline.
  final bool solidLine;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = danger ? c.danger : c.text;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
        decoration: last
            ? null
            : hairlineBelow(solidLine ? c.line : c.field, solidLine ? 1 : .5),
        child: Row(
          spacing: 12,
          children: [
            if (icon != null) NIcon(icon!, size: 22, color: color),
            Expanded(
              child: NBeside(
                align: CrossAxisAlignment.center,
                end: meta == null ? null : NMeta(meta!),
                child: Text(label, style: figtree(16, color: color)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Muted paragraph under a sheet title.
class NSheetNote extends StatelessWidget {
  const NSheetNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: 13), child: NMeta(text));
}

/// Yes/no sheet. Resolves to true only when [confirm] is pressed.
Future<bool> confirmSheet(
  BuildContext context, {
  required String title,
  required String note,
  required String confirm,
  String? cancel,
  bool danger = true,
}) async {
  final yes = await showNSheet<bool>(
    context,
    title: title,
    builder: (context, _) => [
      NSheetNote(note),
      NButton(
        kind: danger ? NButtonKind.danger : NButtonKind.primary,
        label: confirm,
        onPressed: () => Navigator.of(context).pop(true),
      ),
      const SizedBox(height: 10),
      NButton.ghost(
        label: cancel ?? context.l10n.cancel,
        onPressed: () => Navigator.of(context).pop(false),
      ),
    ],
  );
  return yes ?? false;
}

/// Sheet of plain choices; resolves to the picked option. [labelOf] gives the
/// text shown for an option, otherwise the option itself is shown.
Future<String?> pickSheet(
  BuildContext context, {
  required String title,
  required List<String> options,
  String Function(String option)? labelOf,
  String? note,
}) => showNSheet<String>(
  context,
  title: title,
  builder: (context, _) => [
    if (note != null) NSheetNote(note),
    for (final o in options)
      NOption(
        label: labelOf?.call(o) ?? o,
        last: o == options.last,
        onTap: () => Navigator.of(context).pop(o),
      ),
  ],
);

/// Discovery radius picker: slider plus quick choices.
Future<void> showRadiusSheet(BuildContext context) async {
  await showNSheet<void>(
    context,
    title: context.l10n.discoveryRadius,
    builder: (context, _) => [
      NMeta(context.l10n.radiusExplainer),
      const SizedBox(height: 13),
      ValueListenableBuilder<int>(
        valueListenable: radiusKm,
        builder: (context, km, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                NName(context.l10n.within),
                Text(
                  context.l10n.km(km),
                  style: figtree(
                    16,
                    w: 700,
                    color: context.colors.text,
                    tabular: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _RadiusSlider(km: km),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final k in const [1, 20])
                  Text(
                    context.l10n.km(k),
                    style: figtree(
                      12,
                      color: context.colors.muted,
                      tabular: true,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            NChipRow(
              chips: [
                for (final k in const [1, 2, 5, 10, 20])
                  NChip(
                    label: context.l10n.km(k),
                    selected: k == km,
                    onTap: () => radiusKm.value = k,
                  ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      NButton(
        label: context.l10n.done,
        onPressed: () => Navigator.of(context).pop(),
      ),
      const SizedBox(height: 4),
    ],
  );
  if (context.mounted) {
    toast(context, context.l10n.radiusChanged(radiusKm.value));
  }
}

/// The design's track: runs to the thumb's outer edge, with a thin outline.
class _TrackShape extends RoundedRectSliderTrackShape {
  const _TrackShape();

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 0,
  }) {
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
    );
    final track = RRect.fromLTRBR(
      rect.left - 8,
      rect.top,
      rect.right + 8,
      rect.bottom,
      const Radius.circular(4),
    );
    final rtl = textDirection == TextDirection.rtl;
    context.canvas
      ..drawRRect(track, Paint()..color = sliderTheme.inactiveTrackColor!)
      ..drawRRect(
        track.deflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0xFFB2B2B2),
      )
      ..save()
      ..clipRect(
        rtl
            ? Rect.fromLTRB(
                thumbCenter.dx,
                track.top,
                track.right,
                track.bottom,
              )
            : Rect.fromLTRB(
                track.left,
                track.top,
                thumbCenter.dx,
                track.bottom,
              ),
      )
      ..drawRRect(track, Paint()..color = sliderTheme.activeTrackColor!)
      ..restore();
  }
}

class _RadiusSlider extends StatelessWidget {
  const _RadiusSlider({required this.km});

  final int km;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: 16,
      child: SliderTheme(
        data: SliderThemeData(
          trackHeight: 8,
          activeTrackColor: c.primary,
          inactiveTrackColor: const Color(0xFFEFEFEF),
          thumbColor: c.primary,
          overlayShape: SliderComponentShape.noOverlay,
          thumbShape: const RoundSliderThumbShape(
            enabledThumbRadius: 8,
            elevation: 0,
            pressedElevation: 0,
          ),
          tickMarkShape: SliderTickMarkShape.noTickMark,
          trackShape: const _TrackShape(),
        ),
        child: Slider(
          min: 1,
          max: 20,
          divisions: 19,
          value: math.max(1, km).toDouble(),
          semanticFormatterCallback: (v) => context.l10n.km(v.round()),
          onChanged: (v) => radiusKm.value = v.round(),
        ),
      ),
    );
  }
}

/// Asks for how long, then stops all news about what the neighbour does.
Future<void> showMuteSheet(BuildContext context, String id, String name) async {
  final picked = await pickSheet(
    context,
    title: context.l10n.muteName(name),
    note: context.l10n.muteNote,
    options: const ['h8', 'h24', 'forever'],
    labelOf: context.l10n.muteFor,
  );
  if (picked == null || !context.mounted) return;
  final l10n = context.l10n;
  var said = l10n.mutedToast(picked, name);
  try {
    await mutePerson(
      id,
      name,
      hours: switch (picked) {
        'h8' => 8,
        'h24' => 24,
        _ => null,
      },
    );
  } on Failure catch (f) {
    said = l10n.failure(f);
  }
  if (context.mounted) toast(context, said);
}

/// Asks, then hides the neighbour everywhere. Resolves to true when blocked.
Future<bool> confirmBlock(BuildContext context, String id, String name) async {
  final yes = await confirmSheet(
    context,
    title: context.l10n.blockNameQuestion(name),
    note: context.l10n.blockNote,
    confirm: context.l10n.block,
  );
  if (!yes) return false;
  try {
    await blockPerson(id, name);
  } on Failure catch (f) {
    if (context.mounted) toast(context, context.l10n.failure(f));
    return false;
  }
  if (context.mounted) {
    toast(context, context.l10n.blockedToast(name));
  }
  return true;
}

/// Asks the phone for the area, saves it and says how it went.
Future<void> shareArea(BuildContext context) async {
  String said;
  final l10n = context.l10n;
  try {
    await useCurrentArea();
    said = l10n.areaSaved;
  } on AreaProblem catch (p) {
    said = l10n.areaProblem(p);
  } on Failure catch (f) {
    said = l10n.failure(f);
  }
  if (context.mounted) toast(context, said);
}

/// [type] is post, help, event, conversation or user.
Future<void> showReportSheet(
  BuildContext context, {
  required String type,
  required String id,
}) async {
  final l10n = context.l10n;
  final picked = await pickSheet(
    context,
    title: type == 'post' ? l10n.reportPost : l10n.report,
    note: l10n.reportNote,
    options: const ['spam', 'harassment', 'unsafe', 'other'],
    labelOf: (id) => switch (id) {
      'spam' => l10n.reportSpam,
      'harassment' => l10n.reportHarassment,
      'unsafe' => l10n.reportUnsafe,
      _ => l10n.reportOther,
    },
  );
  if (picked == null) return;
  var said = l10n.reportThanks;
  try {
    await feed.report(type, id, picked);
  } on Failure catch (f) {
    said = l10n.failure(f);
  }
  if (context.mounted) toast(context, said);
}

/// Report something a neighbour wrote, or block them. True when blocked.
Future<bool> showNeighbourMenu(
  BuildContext context, {
  required String type,
  required String id,
  required String authorId,
  required String who,
}) async {
  final l10n = context.l10n;
  final picked = await pickSheet(
    context,
    title: l10n.moreOptions,
    options: const ['report', 'block'],
    labelOf: (o) =>
        o == 'report' ? l10n.report : l10n.blockName(who.split(' ').first),
  );
  if (!context.mounted) return false;
  if (picked == 'block') return confirmBlock(context, authorId, who);
  if (picked == 'report') await showReportSheet(context, type: type, id: id);
  return false;
}

/// For a switch that is kept on the server.
Future<void> flipSetting(BuildContext context, String flag) async {
  try {
    await toggleSetting(flag);
  } on Failure catch (f) {
    if (context.mounted) toast(context, context.l10n.failure(f));
  }
}

/// The own picture with a button to change it.
class NAvatarEdit extends StatefulWidget {
  const NAvatarEdit({super.key, required this.label});

  final String label;

  @override
  State<NAvatarEdit> createState() => _NAvatarEditState();
}

class _NAvatarEditState extends State<NAvatarEdit> {
  bool _busy = false;

  Future<void> _change() async {
    final l10n = context.l10n;
    String? picked = 'choose';
    if (store.avatar != null) {
      picked = await pickSheet(
        context,
        title: l10n.changePhoto,
        options: const ['choose', 'remove'],
        labelOf: (id) => id == 'choose' ? l10n.choosePhoto : l10n.removePhoto,
      );
    }
    if (picked == null || !mounted) return;
    setState(() => _busy = true);
    String? said;
    try {
      final chosen = picked == 'choose'
          ? await pickPhotos(1, side: 512)
          : const <Uint8List>[];
      if (chosen.isNotEmpty || picked == 'remove') {
        await saveAvatar(chosen.firstOrNull);
        said = l10n.profileSaved;
      }
    } on UnreadablePhoto {
      said = l10n.photoNotRead;
    } on Failure catch (f) {
      said = l10n.failure(f);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (said != null) toast(context, said);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Row(
      spacing: 12,
      children: [
        if (store.avatar != null)
          NAvatar(initials: store.initials, photo: store.avatar, size: 56),
        Expanded(
          child: NPhotoAdd(label: widget.label, busy: _busy, onTap: _change),
        ),
      ],
    ),
  );
}

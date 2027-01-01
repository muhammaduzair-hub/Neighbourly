import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/data/failure.dart';
import '../../../core/share.dart';
import '../../../core/state/app_state.dart';
import '../../../core/state/session.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../messages/presentation/chat_page.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../create/presentation/composer_page.dart';
import '../../events/presentation/event_page.dart';
import '../../explore/presentation/help_page.dart';
import '../data/feed_repository.dart';
import '../feed_store.dart';
import 'post_page.dart';

/// Home: drag the sun along its path to set the discovery radius; everything
/// within it is listed below like a weather forecast.
class FeedPage extends StatelessWidget {
  const FeedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        BackdropGroup(
          child: RefreshIndicator(
            edgeOffset: topInset(context),
            onRefresh: () async {
              final ok = await refreshFeed();
              if (!context.mounted) return;
              toast(
                context,
                ok ? context.l10n.upToDate : context.l10n.postsNotLoaded,
              );
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.depth == 0 && n.metrics.extentAfter < 600) {
                  unawaited(feedStore.loadMore());
                }
                return false;
              },
              child: ListenableBuilder(
                listenable: appListenable,
                builder: (context, _) {
                  final items = store.nearby();
                  final posts = _posts(context);
                  return CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(top: topInset(context, 0)),
                          child: _SunDial(
                            km: radiusKm.value,
                            count: items.length,
                          ),
                        ),
                      ),
                      if (items.isNotEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverToBoxAdapter(
                            child: _Forecast(items: items),
                          ),
                        ),
                      // Built as they come into view, and so are their photos.
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          bottomInset(context, 100),
                        ),
                        sliver: SliverList.builder(
                          itemCount: posts.length,
                          itemBuilder: (_, i) => posts[i],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        Positioned(
          top: topInset(context),
          right: 20,
          child: const NThemeToggle(),
        ),
      ],
    );
  }

  /// Newest first, unlike the lists by distance, so that older pages are added
  /// at the end.
  List<Widget> _posts(BuildContext context) {
    final near = [
      for (final p in feedStore.posts)
        if (p.km <= radiusKm.value) p,
    ];
    return [
      for (final p in near) PostPan(key: ValueKey(p.id), post: p),
      if (feedStore.failed)
        _note(
          context.l10n.postsNotLoaded,
          context.l10n.tryAgain,
          () => unawaited(refreshFeed()),
        )
      else if (feedStore.loading)
        const _Pan(child: NLoading())
      else if (!store.hasArea)
        _note(
          context.l10n.areaNeeded,
          context.l10n.shareArea,
          () => shareArea(context),
        )
      else if (near.isEmpty)
        _note(
          context.l10n.noPostsWithin(radiusKm.value),
          context.l10n.widenRadius,
          () => showRadiusSheet(context),
        ),
    ];
  }

  Widget _note(String message, String action, VoidCallback onPressed) => _Pan(
    child: Center(
      child: NEmptyState(
        message: message,
        action: NButton(label: action, expand: false, onPressed: onPressed),
      ),
    ),
  );
}

void openNearby(BuildContext context, NearbyItem x) => openPage(
  context,
  x.post != null
      ? PostPage(post: x.post!)
      : x.help != null
      ? HelpPage(help: x.help!)
      : EventPage(event: x.event!),
);

NIcons nearbyIcon(NearbyItem x) => x.event != null
    ? NIcons.cal
    : x.help != null
    ? categoryIcon(x.help!.category)
    : NIcons.chat;

/// The sun on its dashed path, the radius in large type, and how busy it is.
class _SunDial extends StatefulWidget {
  const _SunDial({required this.km, required this.count});

  final int km;
  final int count;

  @override
  State<_SunDial> createState() => _SunDialState();
}

class _SunDialState extends State<_SunDial> {
  static const _min = 1, _max = 20;
  bool _dragging = false;

  /// Point on the path for t in 0..1.
  static Offset _at(double t, double width) => Offset(
    width * (.09 + .82 * t),
    184 - math.sin(math.pi * (.08 + .84 * t)) * 92,
  );

  void _moveTo(double x, double width) {
    final t = ((x / width - .09) / .82).clamp(0.0, 1.0);
    radiusKm.value = (_min + t * (_max - _min)).round();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final km = widget.km;
    // Short phones get a smaller dial so the forecast stays in view.
    final short = MediaQuery.sizeOf(context).height <= 740;
    final word = switch (widget.count) {
      0 => context.l10n.quiet,
      < 4 => context.l10n.fewAbout,
      < 7 => context.l10n.neighbourly,
      _ => context.l10n.lively,
    };
    final digits = '$km';
    final size = short ? 76.0 : 92.0;
    final tight = -.055 * size;

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: short ? 330 : 376),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final sun = _at((km - _min) / (_max - _min), w);
          return Stack(
            children: [
              CustomPaint(
                size: Size(w, 210),
                painter: _PathPainter(c.text.withValues(alpha: .32)),
              ),
              AnimatedPositioned(
                duration: Duration(
                  milliseconds:
                      _dragging || MediaQuery.disableAnimationsOf(context)
                      ? 0
                      : 500,
                ),
                curve: const Cubic(.2, .8, .2, 1),
                left: sun.dx - 29,
                top: sun.dy - 29,
                child: const _Sun(),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 44,
                height: 166,
                child: Semantics(
                  slider: true,
                  label: context.l10n.discoveryRadius,
                  value: context.l10n.km(km),
                  increasedValue: context.l10n.km(math.min(_max, km + 1)),
                  decreasedValue: context.l10n.km(math.max(_min, km - 1)),
                  onIncrease: () => radiusKm.value = math.min(_max, km + 1),
                  onDecrease: () => radiusKm.value = math.max(_min, km - 1),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) => _moveTo(d.localPosition.dx, w),
                    onHorizontalDragStart: (d) {
                      setState(() => _dragging = true);
                      _moveTo(d.localPosition.dx, w);
                    },
                    onHorizontalDragUpdate: (d) =>
                        _moveTo(d.localPosition.dx, w),
                    onHorizontalDragEnd: (_) =>
                        setState(() => _dragging = false),
                    onHorizontalDragCancel: () =>
                        setState(() => _dragging = false),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: short ? 170 : 196,
                child: Text.rich(
                  TextSpan(
                    children: [
                      // The unit starts 4 px after the last digit.
                      TextSpan(text: digits.substring(0, digits.length - 1)),
                      TextSpan(
                        text: digits.substring(digits.length - 1),
                        style: TextStyle(letterSpacing: tight + 4),
                      ),
                      TextSpan(
                        text: context.l10n.kmUnit,
                        style: figtree(30, lh: 1, ls: -.6, color: c.text),
                      ),
                    ],
                  ),
                  // As large as it gets already.
                  textScaler: TextScaler.noScaling,
                  textAlign: TextAlign.center,
                  style: figtree(
                    size,
                    lh: 1,
                    ls: tight,
                    color: c.text,
                    tabular: true,
                  ),
                ),
              ),
              // Not positioned, so the dial grows with large text.
              Padding(
                padding: EdgeInsets.only(top: short ? 250 : 292, bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(minHeight: short ? 26 : 27),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          context.l10n.nearbyCount(word, widget.count),
                          textAlign: TextAlign.center,
                          style: figtree(18, w: 600, color: c.text),
                        ),
                      ),
                    ),
                    Text(
                      context.l10n.dragSun,
                      textAlign: TextAlign.center,
                      style: figtree(15, lh: 1.4, color: c.muted),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Sun extends StatelessWidget {
  const _Sun();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        center: Alignment(-.24, -.32),
        radius: .906,
        colors: [Colors.white, Color(0xFFFFE9A8), Color(0xFFFFD46B)],
        stops: [0, .6, 1],
      ),
      // CSS 0 0 46px 16px: sigma 23, which is this blurRadius in Flutter.
      boxShadow: [
        BoxShadow(
          color: Color.fromRGBO(255, 222, 140, .7),
          blurRadius: 38.97,
          spreadRadius: 16,
        ),
      ],
    ),
    child: SizedBox.square(dimension: 58),
  );
}

class _PathPainter extends CustomPainter {
  const _PathPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (var i = 0; i <= 40; i++) {
      final p = _SunDialState._at(i / 40, size.width);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 8) {
        canvas.drawPath(m.extractPath(d, math.min(d + 2, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) => old.color != color;
}

/// Home panel: like a card, with a stronger blur and tighter padding.
class _Pan extends StatelessWidget {
  const _Pan({
    this.title,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.onTap,
  });

  final String? title;
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pane = Glass(
      radius: 22,
      blur: 26,
      saturation: 1.6,
      edge: c.panEdge,
      padding: padding,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(title!, style: figtree(15, w: 600, color: c.muted)),
              ),
            child,
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: onTap == null
          ? pane
          : Press(onTap: onTap, radius: 22, child: pane),
    );
  }
}

class _Forecast extends StatelessWidget {
  const _Forecast({required this.items});

  final List<NearbyItem> items;

  @override
  Widget build(BuildContext context) {
    final open = [
      for (final x in items)
        if (x.help != null && !x.help!.mine) x.help!,
    ];
    // The soonest, not the closest.
    final next = store
        .nearbyEvents()
        .where((e) => !e.cancelled && !e.started)
        .firstOrNull;
    final tiles = [
      _Tile(
        title: context.l10n.openRequests,
        value: '${open.length}',
        note: open.isEmpty
            ? context.l10n.nobodyNeedsHelp
            : context.l10n.closestAway(open.first.km),
        onTap: () => _explore(1),
      ),
      _Tile(
        title: context.l10n.nextEvent,
        value: next == null
            ? context.l10n.none
            : next.at.difference(DateTime.now()).inDays < 6
            ? context.l10n.weekday(next.at)
            : context.l10n.dayText(next.at),
        note: next == null
            ? context.l10n.tryWiderRadius
            : '${next.title}, ${context.l10n.eventTime(next.at).split(' ').skip(1).join(' ')}',
        onTap: () => _explore(2),
      ),
    ];
    return Column(
      children: [
        _DistanceStrip(items: items),
        if (items.any((x) => x.post == null)) _RangeList(items: items),
        if (tightText(context))
          ...tiles
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [for (final tile in tiles) Expanded(child: tile)],
            ),
          ),
      ],
    );
  }

  void _explore(int segment) {
    exploreSegment.value = segment;
    homeTab.value = 1;
  }
}

/// Distances read like an hourly forecast.
class _DistanceStrip extends StatelessWidget {
  const _DistanceStrip({required this.items});

  final List<NearbyItem> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Pan(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 10),
            child: Text(
              context.l10n.byDistance,
              style: figtree(15, w: 600, color: c.muted),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              spacing: 4,
              children: [
                for (final x in items)
                  Semantics(
                    button: true,
                    label: '${x.title}, ${context.l10n.km(x.km)}',
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => openNearby(context, x),
                      child: Container(
                        width: MediaQuery.textScalerOf(context).scale(62),
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          spacing: 9,
                          children: [
                            Text(
                              context.l10n.kmNumber(x.km),
                              style: figtree(15, w: 600, color: c.text),
                            ),
                            NIcon(nearbyIcon(x), size: 28),
                            Text(
                              context.l10n.nearbyKind(x),
                              style: figtree(14, color: c.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Help and events with a bar for how much of the radius each one uses.
class _RangeList extends StatelessWidget {
  const _RangeList({required this.items});

  final List<NearbyItem> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Pan(
      title: context.l10n.helpAndEvents,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        children: [
          for (final x in items)
            if (x.post == null)
              InkWell(
                onTap: () => openNearby(context, x),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: c.field, width: .5)),
                  ),
                  child: Column(
                    spacing: 2,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 26,
                            height: 24,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: NIcon(nearbyIcon(x), size: 24),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              x.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: figtree(
                                16,
                                w: 600,
                                lh: 1.3,
                                color: c.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 38),
                        child: Row(
                          spacing: 12,
                          children: [
                            Expanded(
                              child: _RangeBar(
                                share: math.max(.03, x.km / radiusKm.value),
                              ),
                            ),
                            Text(
                              context.l10n.km(x.km),
                              style: figtree(14, color: c.muted, tabular: true),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _RangeBar extends StatelessWidget {
  const _RangeBar({required this.share});

  final double share;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: share),
      duration: Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 500,
      ),
      curve: const Cubic(.2, .8, .2, 1),
      builder: (context, v, _) => CustomPaint(
        size: const Size(double.infinity, 5),
        painter: _RangePainter(v, context.colors.primarySoft),
      ),
    );
  }
}

class _RangePainter extends CustomPainter {
  const _RangePainter(this.share, this.track);
  final double share;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const r = Radius.circular(5);
    final x = size.width * share;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r),
      Paint()..color = track,
    );
    final done = Rect.fromLTWH(0, 0, x, size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(done, r),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF4FA9E2), Color(0xFFF2B544)],
        ).createShader(done),
    );
    // 11 px knob with a 2.5 px rim; it hangs 2.5 px below the bar's centre.
    final knob = Offset(x + 2, 5);
    canvas.drawCircle(knob, 8, Paint()..color = const Color(0xFFD08F1C));
    canvas.drawCircle(knob, 5.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_RangePainter old) =>
      old.share != share || old.track != track;
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.value,
    required this.note,
    required this.onTap,
  });

  final String title;
  final String value;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Padding repeats _Pan's so the note can sit at the bottom of the tile.
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Press(
        onTap: onTap,
        radius: 22,
        child: Glass(
          radius: 22,
          blur: 26,
          saturation: 1.6,
          edge: c.panEdge,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 126,
              minWidth: double.infinity,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Text(title, style: figtree(15, w: 600, color: c.muted)),
                    Text(
                      value,
                      style: figtree(36, lh: 1.1, ls: -1.08, color: c.text),
                    ),
                  ],
                ),
                NMeta(note),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PostPan extends StatelessWidget {
  const PostPan({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    // The buttons reach 10 px further out than the text, and 6 px lower.
    return _Pan(
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 8),
      onTap: () => openPage(context, PostPage(post: post)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Text(
                  [
                    post.who,
                    if (!post.mine) context.l10n.km(post.km),
                    context.l10n.ago(post.at),
                    if (post.edited) context.l10n.edited,
                  ].join(', '),
                  style: figtree(15, w: 600, color: context.colors.muted),
                ),
                NBody(post.text, plain: true),
                if (post.media.isNotEmpty)
                  NPhotos(paths: post.media, who: post.who, crop: true),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _PostActions(post: post),
        ],
      ),
    );
  }
}

class _PostActions extends StatelessWidget {
  const _PostActions({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      spacing: 6,
      children: [
        _Action(
          icon: NIcons.heart,
          filled: post.liked,
          color: post.liked ? c.primary : c.muted,
          text: '${post.likes}',
          label: context.l10n.like,
          on: post.liked,
          onTap: () => _like(context),
        ),
        _Action(
          icon: NIcons.chat,
          color: c.muted,
          text: '${post.comments}',
          label: context.l10n.commentsCount(post.comments),
          onTap: () => openPage(context, PostPage(post: post)),
        ),
        _Action(
          icon: NIcons.share,
          color: c.muted,
          label: context.l10n.share,
          onTap: () => share(context, text: _shared(context)),
        ),
        const Spacer(),
        _Action(
          icon: NIcons.dots,
          color: c.muted,
          label: context.l10n.morePostOptions(post.who),
          onTap: () => _menu(context),
        ),
      ],
    );
  }

  Future<void> _like(BuildContext context) async {
    try {
      await feedStore.toggleLike(post);
    } on Failure catch (f) {
      if (context.mounted) toast(context, context.l10n.failure(f));
    }
  }

  /// Without the name: the author shared it with neighbours only.
  String _shared(BuildContext context) => context.l10n.sharedPost(post.text);

  Future<void> _save(BuildContext context) async {
    // On the list of saved posts the row goes, and its context with it.
    final page = Navigator.of(context).context;
    final l10n = context.l10n;
    String said;
    try {
      if (!await feedStore.toggleSaved(post)) return;
      said = post.saved ? l10n.savedToList : l10n.postUnsaved;
    } on Failure catch (f) {
      said = l10n.failure(f);
    }
    if (page.mounted) toast(page, said);
  }

  Future<void> _delete(BuildContext context) async {
    final yes = await confirmSheet(
      context,
      title: context.l10n.deletePostQuestion,
      note: context.l10n.deletePostNote,
      confirm: context.l10n.delete,
    );
    if (!yes || !context.mounted) return;
    // The post's row is gone once it is deleted, so its context is too.
    final page = Navigator.of(context).context;
    final l10n = context.l10n;
    var said = l10n.postDeleted;
    try {
      await feedStore.delete(post);
    } on Failure catch (f) {
      said = l10n.failure(f);
    }
    if (page.mounted) toast(page, said);
  }

  Future<void> _menu(BuildContext context) async {
    final first = post.who.split(' ').first;
    final picked = await showNSheet<String>(
      context,
      title: context.l10n.postBy(post.who),
      builder: (context, _) => [
        for (final (icon, label, id) in [
          if (post.canEdit) (NIcons.pen, context.l10n.editPost, 'edit'),
          if (!post.mine) ...[
            (NIcons.chat, context.l10n.messageName(first), 'message'),
            (
              NIcons.save,
              post.saved ? context.l10n.unsavePost : context.l10n.savePost,
              'save',
            ),
          ],
          (NIcons.share, context.l10n.shareWithNeighbours, 'share'),
          if (post.mine)
            (NIcons.trash, context.l10n.deletePost, 'delete')
          else ...[
            (NIcons.flag, context.l10n.reportPost, 'report'),
            (NIcons.belloff, context.l10n.muteName(first), 'mute'),
            (NIcons.block, context.l10n.blockName(first), 'block'),
          ],
        ])
          NOption(
            icon: icon,
            label: label,
            danger: id == 'block' || id == 'delete',
            last: id == 'block' || id == 'delete',
            onTap: () => Navigator.of(context).pop(id),
          ),
      ],
    );
    if (!context.mounted) return;
    switch (picked) {
      case 'edit':
        await openPage<void>(
          context,
          ComposerPage(type: ComposeType.post, post: post),
        );
      case 'delete':
        await _delete(context);
      case 'message':
        await openPage<void>(context, ChatPage.about(NearbyItem.post(post)));
      case 'save':
        await _save(context);
      case 'share':
        await share(context, text: _shared(context));
      case 'report':
        await showReportSheet(context, type: 'post', id: post.id);
      case 'mute':
        await showMuteSheet(context, post.authorId, post.who);
      case 'block':
        await confirmBlock(context, post.authorId, post.who);
    }
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
    this.text,
    this.filled = false,
    this.on,
  });

  final NIcons icon;
  final Color color;
  final String label;
  final String? text;
  final bool filled;

  /// Whether it is switched on, for screen readers. Null when it is no switch.
  final bool? on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: on,
      label: label,
      value: on == null ? null : text,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: 44,
          constraints: const BoxConstraints(minWidth: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              NIcon(icon, color: color, filled: filled),
              if (text != null) Text(text!, style: figtree(14, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

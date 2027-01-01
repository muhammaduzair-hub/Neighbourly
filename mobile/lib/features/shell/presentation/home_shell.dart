import 'package:flutter/material.dart';

import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../create/presentation/create_sheet.dart';
import '../../explore/presentation/explore_page.dart';
import '../../feed/presentation/feed_page.dart';
import '../../messages/activity_store.dart';
import '../../messages/chat_store.dart';
import '../../messages/presentation/messages_page.dart';
import '../../profile/presentation/profile_page.dart';

/// The four tabs over the shared sky and town. Create opens a sheet instead of a tab.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _create = 2;

  static const _pages = [
    FeedPage(),
    ExplorePage(),
    SizedBox.shrink(),
    MessagesPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return SkyBackground(
      town: true,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: ValueListenableBuilder<int>(
          valueListenable: homeTab,
          builder: (context, index, _) => Stack(
            children: [
              IndexedStack(
                index: index,
                sizing: StackFit.expand,
                children: _pages,
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: ListenableBuilder(
                  listenable: Listenable.merge([chatStore, activityStore]),
                  builder: (context, _) => _TabBar(
                    unread: chatStore.unread + activityStore.unread,
                    index: index,
                    onTap: (i) => i == _create
                        ? showCreateSheet(context)
                        : homeTab.value = i,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flush glass bar along the bottom, with a marker that slides to the active tab.
class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.index,
    required this.onTap,
    required this.unread,
  });

  /// Shown on Messages.
  final int unread;

  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final tabs = [
      (NTabIcons.home, l.home),
      (NTabIcons.explore, l.explore),
      (NTabIcons.create, l.create),
      (NTabIcons.messages, l.messages),
      (NTabIcons.profile, l.profile),
    ];
    return ClipRect(
      child: BackdropFilter(
        filter: frost(22, 1.7),
        child: Container(
          height: 58 + bottomInset(context, 24),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: c.solid.withValues(alpha: .62),
            border: Border(top: BorderSide(color: c.line)),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth / tabs.length;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: Duration(
                      milliseconds: MediaQuery.disableAnimationsOf(context)
                          ? 0
                          : 500,
                    ),
                    curve: const Cubic(.3, 1.35, .5, 1),
                    left: w * index,
                    top: 0,
                    width: w,
                    height: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.primary,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 6,
                    height: 51,
                    child: Row(
                      children: [
                        for (final (i, (icon, label)) in tabs.indexed)
                          Expanded(
                            child: Semantics(
                              selected: i == index,
                              button: true,
                              child: InkWell(
                                onTap: () => onTap(i),
                                child: _Tab(
                                  icon: icon,
                                  label: label,
                                  selected: i == index,
                                  count: i == 3 ? unread : 0,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.icon,
    required this.label,
    required this.selected,
    this.count = 0,
  });

  final NTabIcons icon;
  final String label;
  final bool selected;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = selected ? c.primary : c.text;
    final drawn = Badge(
      isLabelVisible: count > 0,
      backgroundColor: c.primary,
      label: Text(
        count > 99 ? '99+' : '$count',
        // Or it covers the icon.
        textScaler: TextScaler.noScaling,
        semanticsLabel: context.l10n.unreadCount(count),
        style: figtree(11, w: 700, color: c.onPrimary),
      ),
      child: NTabIcon(icon, color: color, selected: selected),
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 2,
      children: [
        selected ? _TabBounce(child: drawn) : drawn,
        Text(
          label,
          // Five labels share the width, so they grow less than other text.
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: 1.3),
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
          style: figtree(11, w: selected ? 700 : 400, color: color),
        ),
      ],
    );
  }
}

/// Prototype `tabBounce`: the active tab icon lifts 4 px and swells to 1.14x,
/// then settles. Plays each time the tab becomes selected.
class _TabBounce extends StatefulWidget {
  const _TabBounce({required this.child});

  final Widget child;

  @override
  State<_TabBounce> createState() => _TabBounceState();
}

class _TabBounceState extends State<_TabBounce>
    with SingleTickerProviderStateMixin {
  static const _spring = Cubic(0.34, 1.56, 0.64, 1);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  )..forward();

  // Keyframes: 0% rest, 40% lifted and swollen, 100% rest.
  late final Animation<double> _lift = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 0.0, end: -4.0).chain(CurveTween(curve: _spring)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(begin: -4.0, end: 0.0).chain(CurveTween(curve: _spring)),
      weight: 60,
    ),
  ]).animate(_c);

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 1.14).chain(CurveTween(curve: _spring)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.14, end: 1.0).chain(CurveTween(curve: _spring)),
      weight: 60,
    ),
  ]).animate(_c);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, _lift.value),
        child: Transform.scale(scale: _scale.value, child: child),
      ),
      child: widget.child,
    );
  }
}

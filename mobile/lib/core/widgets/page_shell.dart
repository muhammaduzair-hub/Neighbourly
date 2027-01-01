import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_widgets.dart';
import 'scenes.dart';

/// The design is drawn for a 47 px status bar: content starts at [design] px.
/// Taller status bars push everything down by the difference.
double topInset(BuildContext context, [double design = 52]) =>
    design + math.max(0, MediaQuery.paddingOf(context).top - 47);

/// The design leaves [design] px at the bottom, enough for a gesture bar.
/// A taller system bar (Android's three buttons) takes its own height.
double bottomInset(BuildContext context, double design) {
  final system = MediaQuery.paddingOf(context).bottom;
  return system > 34 ? math.max(design, system + 8) : design;
}

/// Sky gradient, optionally with the town along the bottom.
class SkyBackground extends StatelessWidget {
  const SkyBackground({super.key, required this.child, this.town = false});

  final Widget child;
  final bool town;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: context.colors.sky),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (town)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 330,
              child: NTown(),
            ),
          child,
        ],
      ),
    );
  }
}

/// Large title and the theme toggle at the top of every tab.
class TabHeader extends StatelessWidget {
  const TabHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, topInset(context), 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: figtree(24, w: 600, ls: -.4, color: context.colors.text),
            ),
          ),
          const NThemeToggle(),
        ],
      ),
    );
  }
}

/// A tab: header above scrolling content that runs behind the tab bar.
class TabScaffold extends StatelessWidget {
  const TabScaffold({
    super.key,
    required this.title,
    required this.children,
    this.onRefresh,
  });

  final String title;
  final List<Widget> children;

  /// Pull down to run this.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final onRefresh = this.onRefresh;
    final body = SingleChildScrollView(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset(context, 100)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    return Column(
      children: [
        TabHeader(title),
        Expanded(
          child: BackdropGroup(
            child: onRefresh == null
                ? body
                : RefreshIndicator(onRefresh: onRefresh, child: body),
          ),
        ),
      ],
    );
  }
}

/// Detail and form screens: back button and title on top, scrolling content,
/// and an optional row of [footer] buttons that stays put.
class SubPage extends StatelessWidget {
  const SubPage({
    super.key,
    this.title = '',
    this.titleSize = 19,
    this.heading,
    this.trailing,
    required this.children,
    this.footer = const [],
    this.bottomBar,
    this.closeIcon = false,
    this.onBack,
    this.controller,
    this.fromEnd = false,
  });

  final String title;
  final double titleSize;

  /// Replaces [title] (the chat header).
  final Widget? heading;
  final Widget? trailing;
  final List<Widget> children;
  final List<Widget> footer;

  /// Full-width bar under the content (the chat composer).
  final Widget? bottomBar;
  final bool closeIcon;
  final VoidCallback? onBack;
  final ScrollController? controller;

  /// Starts at the end and stays there when something is added.
  final bool fromEnd;

  @override
  Widget build(BuildContext context) {
    final padding = EdgeInsets.fromLTRB(
      16,
      0,
      16,
      footer.isEmpty && bottomBar == null ? bottomInset(context, 24) : 24,
    );
    // With very large text a button or a label takes the room of the title.
    final titleBelow =
        heading == null &&
        trailing != null &&
        trailing is! NIconButton &&
        tightText(context);
    final text = Semantics(
      header: true,
      child: Text(
        title,
        style: figtree(titleSize, w: 600, ls: -.4, color: context.colors.text),
      ),
    );
    return SkyBackground(
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, topInset(context), 20, 12),
              child: Row(
                children: [
                  NIconButton(
                    icon: closeIcon ? NIcons.x : NIcons.left,
                    tooltip: closeIcon ? context.l10n.close : context.l10n.back,
                    onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: titleBelow ? const SizedBox() : heading ?? text,
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 10),
                    trailing!,
                  ],
                ],
              ),
            ),
            if (titleBelow)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: text,
              ),
            Expanded(
              child: BackdropGroup(
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    controller: controller,
                    reverse: fromEnd,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: padding,
                    child: ConstrainedBox(
                      // Keeps a short page at the top when it is reversed.
                      constraints: BoxConstraints(
                        minHeight: fromEnd
                            ? math.max(0, box.maxHeight - padding.vertical)
                            : 0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (footer.isNotEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  bottomInset(context, 22),
                ),
                child: EvenRow(footer),
              ),
            ?bottomBar,
          ],
        ),
      ),
    );
  }
}

/// Buttons side by side, sharing the width.
class EvenRow extends StatelessWidget {
  const EvenRow(
    this.children, {
    super.key,
    this.gap = 10,
    this.gapBelow = 10,
    this.top = false,
  });

  final List<Widget> children;
  final double gap;

  /// The space between them when they are below each other.
  final double gapBelow;

  /// Lines up their tops instead of their middles.
  final bool top;

  @override
  Widget build(BuildContext context) => tightText(context)
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gapBelow,
          children: children,
        )
      : Row(
          crossAxisAlignment: top
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          spacing: gap,
          children: [for (final x in children) Expanded(child: x)],
        );
}

Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

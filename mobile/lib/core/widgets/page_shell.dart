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
  const TabScaffold({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabHeader(title),
        Expanded(
          child: BackdropGroup(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                bottomInset(context, 100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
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

  @override
  Widget build(BuildContext context) {
    return SkyBackground(
      child: Scaffold(
        body: Column(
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
                    child:
                        heading ??
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: figtree(
                              titleSize,
                              w: 600,
                              ls: -.4,
                              color: context.colors.text,
                            ),
                          ),
                        ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 10),
                    trailing!,
                  ],
                ],
              ),
            ),
            Expanded(
              child: BackdropGroup(
                child: SingleChildScrollView(
                  controller: controller,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    footer.isEmpty && bottomBar == null
                        ? bottomInset(context, 24)
                        : 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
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
                child: ButtonRow(footer),
              ),
            ?bottomBar,
          ],
        ),
      ),
    );
  }
}

/// Buttons side by side, sharing the width.
class ButtonRow extends StatelessWidget {
  const ButtonRow(this.buttons, {super.key, this.gap = 10});

  final List<Widget> buttons;
  final double gap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < buttons.length; i++) ...[
        if (i > 0) SizedBox(width: gap),
        Expanded(child: buttons[i]),
      ],
    ],
  );
}

Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

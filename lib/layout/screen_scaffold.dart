// ABOUTME: Responsive scaffold wrapper — replaces raw Scaffold in every screen.
// ABOUTME: Mobile renders Scaffold+AppBar; desktop renders constrained body only.

import 'package:flutter/material.dart';

import 'breakpoints.dart';
import '../widgets/guidance.dart';

class ScreenScaffold extends StatelessWidget {
  const ScreenScaffold({
    super.key,
    required this.title,
    required this.child,
    this.fullWidth = false,
    this.guidanceKey,
  });

  final String title;
  final Widget child;
  final bool fullWidth;
  final GuidanceScreen? guidanceKey;

  @override
  Widget build(BuildContext context) {
    final screen = guidanceKey;
    final content = screen == null
        ? child
        : ScreenGuidance(screen: screen, child: child);
    if (!isDesktop(context)) {
      return Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [if (screen != null) GuidanceHelpButton(screen: screen)],
        ),
        body: content,
      );
    }

    final desktopContent = screen == null
        ? content
        : Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: GuidanceHelpButton(screen: screen),
              ),
              Expanded(child: content),
            ],
          );
    if (fullWidth) {
      return desktopContent;
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: desktopContent,
        ),
      ),
    );
  }
}

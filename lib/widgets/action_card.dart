// ABOUTME: Displays a full-width action with an icon, subtitle, and chevron.
// ABOUTME: Shares card styling and accessible tap behavior across app actions.

import 'package:flutter/material.dart';

import '../theme.dart';

class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.semanticsLabel,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final String semanticsLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final disabled = onTap == null;
    return Semantics(
      container: true,
      button: true,
      enabled: !disabled,
      label: semanticsLabel,
      onTap: onTap,
      child: DecoratedBox(
        decoration: cardDecoration,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            excludeFromSemantics: true,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Opacity(
                    opacity: disabled ? 0.5 : 1.0,
                    child: Icon(icon, color: primary, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Opacity(
                    opacity: disabled ? 0.5 : 1.0,
                    child: Icon(Icons.chevron_right, color: primary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : empty_state_widget.dart
// Fungsi : Shared empty state widget untuk tab sections
// Dipakai oleh: active/completed/all_sessions_section.dart
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class EmptyStateWidget extends StatelessWidget {
  final String message;
  const EmptyStateWidget({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.hourglass_empty,
            size: 64,
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: AppTheme.spacingMd),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

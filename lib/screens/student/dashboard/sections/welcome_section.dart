// ══════════════════════════════════════════════════════════════
// FILE   : welcome_section.dart
// SECTION: Welcome
// Fungsi : Gradient card dengan sapaan, nama siswa, dan nama kelas
// State  : DashboardState via dashboardProvider
// Methods: getGreeting(), getUserClass()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../theme/app_theme.dart';
import '../dashboard_notifier.dart';

class WelcomeSection extends ConsumerWidget {
  const WelcomeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authProvider = ref.watch(authProviderProvider);
    final notifier = ref.read(dashboardProvider.notifier);
    final greeting = notifier.getGreeting(DateTime.now());
    final userClass = notifier.getUserClass();

    return Card(
      elevation: AppTheme.elevationSm,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryBlue,
              AppTheme.primaryBlue.withValues(alpha: 0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              greeting,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onError
                        .withValues(alpha: 0.9),
                  ),
            ),
            const SizedBox(height: AppTheme.spacingXs),
            Text(
              authProvider.displayName,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onError,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Kelas: $userClass',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onError
                        .withValues(alpha: 0.8),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : recent_results_section.dart
// SECTION: Recent Results
// Fungsi : Header "Hasil Terkini" + scroll container + list ResultCard
// State  : DashboardState via dashboardProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../dashboard_notifier.dart';
import 'result_card.dart';

class RecentResultsSection extends ConsumerWidget {
  const RecentResultsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Hasil Terkini',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            if (state.recentResults.length > 3)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${state.recentResults.length} Hasil',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              )
            else
              TextButton(
                onPressed: () => context.go('/student/results'),
                child: const Text('Lihat Semua'),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        if (state.recentResults.isEmpty)
          _buildEmptyState(context)
        else
          Container(
            constraints: BoxConstraints(
              maxHeight:
                  state.recentResults.length > 3 ? 280 : double.infinity,
            ),
            child: SingleChildScrollView(
              physics: state.recentResults.length > 3
                  ? const AlwaysScrollableScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: Column(
                children: state.recentResults
                    .map((result) => ResultCard(result: result))
                    .toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Card(
        elevation: AppTheme.elevationSm,
        color: Theme.of(context).colorScheme.surfaceContainer,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            children: [
              Icon(
                Icons.assessment_outlined,
                size: 48,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                'Belum Ada Hasil',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Text(
                'Kerjakan ujian untuk melihat hasil di sini',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

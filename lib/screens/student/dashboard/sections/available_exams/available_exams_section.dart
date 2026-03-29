// ══════════════════════════════════════════════════════════════
// FILE   : available_exams_section.dart
// SECTION: Available Exams
// Fungsi : Header "Ujian Tersedia" + scroll container + list ExamCard
//          Empty state berbeda tergantung studentClass ada/tidak
// State  : DashboardState via dashboardProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../dashboard_notifier.dart';
import 'exam_card.dart';

class AvailableExamsSection extends ConsumerWidget {
  const AvailableExamsSection({super.key});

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
              'Ujian Tersedia',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            if (state.availableExams.length > 3)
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
                  '${state.availableExams.length} Ujian',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              )
            else
              TextButton(
                onPressed: () => context.go('/student/exams'),
                child: const Text('Lihat Semua'),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        if (state.availableExams.isEmpty)
          _buildEmptyState(context, state)
        else
          Container(
            constraints: BoxConstraints(
              maxHeight:
                  state.availableExams.length > 3 ? 280 : double.infinity,
            ),
            child: SingleChildScrollView(
              physics: state.availableExams.length > 3
                  ? const AlwaysScrollableScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: Column(
                children: state.availableExams
                    .map((exam) => ExamCard(exam: exam))
                    .toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, DashboardState state) {
    final hasClass = state.studentClass != null;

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
                hasClass ? Icons.quiz_outlined : Icons.class_outlined,
                size: 48,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                hasClass ? 'Tidak Ada Ujian' : 'Belum Ada Kelas',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

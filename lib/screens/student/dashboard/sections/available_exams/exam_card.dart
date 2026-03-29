// ══════════════════════════════════════════════════════════════
// FILE   : exam_card.dart
// SECTION: Available Exams → Card
// Fungsi : Card per ujian — status sync dari completedExamResultIds
//          (tidak ada FutureBuilder — fix N+1)
// State  : DashboardState via dashboardProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../dashboard_notifier.dart';

class ExamCard extends ConsumerWidget {
  final Map<String, dynamic> exam;

  const ExamCard({super.key, required this.exam});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);
    final examId = exam['id'] as String;

    final startTime = DateTime.parse(exam['start_time'] as String);
    final endTime = DateTime.parse(exam['end_time'] as String);
    final now = DateTime.now();

    final hasCompleted = state.completedExamResultIds.containsKey(examId);
    final canStart = now.isAfter(startTime) && now.isBefore(endTime);

    String status;
    Color statusColor;

    if (hasCompleted) {
      status = 'Selesai';
      statusColor = AppTheme.materialGreen;
    } else if (now.isBefore(startTime)) {
      status = 'Akan Dimulai';
      statusColor = AppTheme.accentYellowOrange;
    } else if (now.isAfter(endTime)) {
      status = 'Telah Berakhir';
      statusColor = Theme.of(context).colorScheme.onSurface;
    } else {
      status = 'Berlangsung';
      statusColor = AppTheme.primaryBlue;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () {
          if (hasCompleted) {
            final resultId = state.completedExamResultIds[examId];
            if (resultId != null) {
              context.go('/student/result/$resultId');
            }
          } else if (canStart) {
            context.go('/student/exam/$examId');
          }
        },
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exam['title'] ?? 'Ujian Tanpa Judul',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: AppTheme.spacingXs),
                    Row(
                      children: [
                        Icon(Icons.menu_book,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          exam['subjects']?['name'] ??
                              'Tidak Ada Mata Pelajaran',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant),
                        ),
                        const SizedBox(width: AppTheme.spacingMd),
                        Icon(Icons.timer_outlined,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          '${exam['exam_types']?['duration_minutes'] ?? 0} menit',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingSm,
                      vertical: AppTheme.spacingXs,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingSm),
                  if (hasCompleted)
                    Icon(Icons.assessment_outlined,
                        color: AppTheme.materialGreen, size: 24)
                  else if (canStart)
                    Icon(Icons.play_circle,
                        color: Theme.of(context).colorScheme.primary, size: 24)
                  else
                    Icon(
                      status == 'Telah Berakhir'
                          ? Icons.lock_clock
                          : Icons.schedule,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                      size: 24,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : exam_card.dart
// SECTION: Exam Card
// Fungsi : Card per ujian dengan status sync dan tombol aksi
// State  : ExamListState via examListProvider
// Methods: (read-only, tidak ada update)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../exam_list_notifier.dart';

class ExamCard extends ConsumerWidget {
  final Map<String, dynamic> exam;

  const ExamCard({super.key, required this.exam});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examListProvider);

    final examId = exam['id'] as String;
    final startTime = DateTime.parse(exam['start_time'] as String);
    final endTime = DateTime.parse(exam['end_time'] as String);
    final now = DateTime.now();

    // Status dihitung sync dari completedExamResultIds — tidak ada FutureBuilder (fix N+1)
    final hasCompleted = state.completedExamResultIds.containsKey(examId);
    final canStart = now.isAfter(startTime) && now.isBefore(endTime) && !hasCompleted;

    String status;
    Color statusColor;
    IconData statusIcon;

    if (hasCompleted) {
      status = 'Selesai';
      statusColor = AppTheme.materialGreen;
      statusIcon = Icons.assessment_outlined;
    } else if (now.isBefore(startTime)) {
      status = 'Akan Dimulai';
      statusColor = AppTheme.accentYellowOrange;
      statusIcon = Icons.schedule;
    } else if (now.isAfter(endTime)) {
      status = 'Telah Berakhir';
      statusColor = Theme.of(context).colorScheme.onSurface;
      statusIcon = Icons.check_circle_outline;
    } else {
      status = 'Sedang Berlangsung';
      statusColor = AppTheme.primaryBlue;
      statusIcon = Icons.play_circle_outline;
    }

    final buttonLabel = hasCompleted
        ? 'Lihat Hasil'
        : (canStart ? 'Mulai Ujian' : status);

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Judul + status badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    exam['title'] ?? 'Ujian Tanpa Judul',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingSm,
                    vertical: AppTheme.spacingXs,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 16, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingMd),

            // Mata pelajaran + durasi
            Row(
              children: [
                Icon(
                  Icons.menu_book,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppTheme.spacingXs),
                Text(
                  exam['subjects']?['name'] ?? 'Tidak Ada Mata Pelajaran',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.8),
                      ),
                ),
                const Spacer(),
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppTheme.spacingXs),
                Text(
                  '${exam['exam_types']?['duration_minutes'] ?? 0} menit',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.8),
                      ),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingMd),

            // Informasi waktu
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.play_circle,
                          size: 16, color: AppTheme.primaryBlue),
                      const SizedBox(width: AppTheme.spacingXs),
                      Text(
                        'Mulai: ${ExamListNotifier.formatDateTime(startTime)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacingXs),
                  Row(
                    children: [
                      Icon(Icons.stop_circle,
                          size: 16, color: AppTheme.primaryBlue),
                      const SizedBox(width: AppTheme.spacingXs),
                      Text(
                        'Selesai: ${ExamListNotifier.formatDateTime(endTime)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacingLg),

            // Tombol aksi
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (hasCompleted || canStart)
                    ? () {
                        if (hasCompleted) {
                          final resultId =
                              state.completedExamResultIds[examId];
                          if (resultId != null) {
                            context.go('/student/result/$resultId');
                          }
                        } else {
                          context.go('/student/exam/$examId');
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: hasCompleted
                      ? AppTheme.materialGreen
                      : (canStart
                          ? AppTheme.primaryBlue
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.3)),
                  foregroundColor: (hasCompleted || canStart)
                      ? AppTheme.pureWhite
                      : Theme.of(context).colorScheme.onSurface,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  buttonLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

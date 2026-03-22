// ══════════════════════════════════════════════════════════════
// FILE   : exam_header_section.dart
// SECTION: Exam Header
// Fungsi : Menampilkan info ujian (judul, status) dan 3 stat cards
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: -
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_monitor_notifier.dart';

class ExamHeaderSection extends ConsumerWidget {
  final String examId;
  const ExamHeaderSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examMonitorProvider(examId));

    if (state.exam == null) return const SizedBox.shrink();
    final exam = state.exam!;

    final now = DateTime.now();
    final startTime = DateTime.parse(exam['start_time']);
    final endTime = DateTime.parse(exam['end_time']);
    final isActive = now.isAfter(startTime) && now.isBefore(endTime);

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exam['title'] ?? 'Tanpa Judul',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${exam['subjects']?['name'] ?? 'N/A'} - ${exam['classes']?['name'] ?? 'N/A'}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isActive ? AppTheme.materialGreen : AppTheme.grey500,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  isActive ? 'Aktif' : 'Tidak Aktif',
                  style: const TextStyle(
                    color: AppTheme.pureWhite,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingMd),
          Row(
            children: [
              _buildStatCard(context, 'Total Peserta', '${state.allSessions.length}', Icons.people_outline),
              const SizedBox(width: AppTheme.spacingMd),
              _buildStatCard(context, 'Sedang Mengerjakan', '${state.activeSessions.length}', Icons.live_help, AppTheme.materialOrange),
              const SizedBox(width: AppTheme.spacingMd),
              _buildStatCard(context, 'Selesai', '${state.completedSessions.length}', Icons.check_circle, AppTheme.materialGreen),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String label, String value, IconData icon, [Color? color]) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: (color ?? Theme.of(context).colorScheme.primary).withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color ?? Theme.of(context).colorScheme.primary, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color ?? Theme.of(context).colorScheme.primary,
                  ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

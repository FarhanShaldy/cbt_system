// ══════════════════════════════════════════════════════════════
// FILE   : available_exam_card.dart
// Fungsi : Card ujian UAS/UTS yang tersedia untuk diawasi
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../../theme/app_theme.dart';

class AvailableExamCard extends StatelessWidget {
  final Map<String, dynamic> exam;
  final VoidCallback onRegister;
  final bool actionLoading;

  const AvailableExamCard({
    super.key,
    required this.exam,
    required this.onRegister,
    this.actionLoading = false,
  });

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '-';
    try {
      final dt = DateTime.parse(dateStr);
      return '${dt.day.toString().padLeft(2, '0')}/'
          '${dt.month.toString().padLeft(2, '0')}/'
          '${dt.year} '
          '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '-';
    }
  }

  Color _statusColor(String? status) {
    switch (status) {
      case 'Active':
        return AppTheme.materialGreen;
      case 'Scheduled':
        return AppTheme.primaryBlue;
      default:
        return AppTheme.navyDarkGray;
    }
  }

  String _statusLabel(String? status) {
    switch (status) {
      case 'Active':
        return 'Aktif';
      case 'Scheduled':
        return 'Dijadwalkan';
      default:
        return status ?? '-';
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = exam['title'] as String? ?? '-';
    final subjectName = exam['subjects']?['name'] as String? ?? '-';
    final gradeLevel = exam['classes']?['grade_level']?.toString() ?? '';
    final className = exam['classes']?['name'] as String? ?? '-';
    final classLabel = gradeLevel.isNotEmpty ? '$gradeLevel $className' : className;
    final typeName = exam['exam_types']?['name'] as String? ?? '-';
    final status = exam['status'] as String?;
    final startTime = _formatDate(exam['start_time'] as String?);
    final endTime = _formatDate(exam['end_time'] as String?);

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ──────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor:
                      AppTheme.materialGreen.withValues(alpha: 0.15),
                  child: const Icon(Icons.assignment_outlined,
                      color: AppTheme.materialGreen, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$subjectName · $classLabel',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Type badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.materialOrange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    typeName,
                    style: const TextStyle(
                      color: AppTheme.materialOrange,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // ── Info row ─────────────────────────────────────
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: TextStyle(
                      color: _statusColor(status),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.schedule,
                    size: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '$startTime – $endTime',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 4),

            // ── Action ───────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton.icon(
                  onPressed: actionLoading ? null : onRegister,
                  icon: actionLoading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppTheme.pureWhite),
                        )
                      : const Icon(Icons.add_circle_outline, size: 16),
                  label: const Text('Daftar Jadi Pengawas'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.materialGreen,
                    foregroundColor: AppTheme.pureWhite,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

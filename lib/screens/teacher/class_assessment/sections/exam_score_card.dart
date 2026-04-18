// ══════════════════════════════════════════════════════════════
// FILE   : exam_score_card.dart
// Fungsi : Card ujian + rata-rata nilai di halaman Daftar Penilaian
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../exams/exams_notifier.dart';

class ExamScoreCard extends StatelessWidget {
  final Map<String, dynamic> exam;

  const ExamScoreCard({super.key, required this.exam});

  String _formatDate(String? raw) {
    if (raw == null) return '—';
    try {
      final dt = DateTime.parse(raw).add(const Duration(hours: 7)); // WIB
      return '${dt.day.toString().padLeft(2, '0')}/'
          '${dt.month.toString().padLeft(2, '0')}/'
          '${dt.year}';
    } catch (_) {
      return '—';
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = exam['title'] as String? ?? 'Ujian';
    final status = exam['status'] as String? ?? '';
    final examTypeName =
        (exam['exam_types'] as Map?)?['name'] as String? ?? '';
    final startTime = exam['start_time'] as String?;
    final avgScore = exam['average_score'] as double?;
    final participantCount = (exam['participant_count'] as int?) ?? 0;
    final statusColor = ExamsNotifier.getStatusColor(status);
    final statusLabel = ExamsNotifier.getExamStatusLabel(status);

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () => context.push('/teacher/exams/${exam['id']}'),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header row ──
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor:
                        statusColor.withValues(alpha: 0.15),
                    child: Icon(Icons.quiz_outlined,
                        color: statusColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // ── Metadata row ──
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  if (examTypeName.isNotEmpty)
                    _MetaChip(
                        icon: Icons.category_outlined,
                        label: examTypeName),
                  if (startTime != null)
                    _MetaChip(
                        icon: Icons.calendar_today,
                        label: _formatDate(startTime)),
                  _MetaChip(
                    icon: Icons.people_outline,
                    label: '$participantCount peserta',
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // ── Score row ──
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rata-rata Nilai',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          avgScore == null
                              ? '—'
                              : avgScore.toStringAsFixed(1),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: _scoreColor(avgScore),
                              ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios,
                      size: 16, color: AppTheme.navyDarkGray),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _scoreColor(double? score) {
    if (score == null) return AppTheme.navyDarkGray;
    if (score >= 80) return AppTheme.materialGreen;
    if (score >= 60) return AppTheme.materialOrange;
    return AppTheme.materialRed;
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon,
            size: 14,
            color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

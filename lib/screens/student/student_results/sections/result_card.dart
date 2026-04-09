// ══════════════════════════════════════════════════════════════
// FILE   : result_card.dart
// Fungsi : Card per hasil ujian dengan score badge dan progress bar
// State  : Menerima data via constructor dari ResultsListSection
// Methods: navigasi via context.go (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';

class ResultCard extends StatelessWidget {
  final Map<String, dynamic> result;

  const ResultCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final score = (result['percentage'] ?? 0).toDouble();

    Color scoreColor;
    if (score >= 80) {
      scoreColor = AppTheme.materialGreen;
    } else if (score >= 60) {
      scoreColor = AppTheme.accentYellowOrange;
    } else {
      scoreColor = AppTheme.materialRed;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () => context.go('/student/result/${result['id']}'),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      result['exam_title'] ?? 'Ujian Tanpa Judul',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingMd,
                      vertical: AppTheme.spacingSm,
                    ),
                    decoration: BoxDecoration(
                      color: scoreColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Text(
                      '${score.toStringAsFixed(1)}%',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: scoreColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Row(
                children: [
                  Icon(
                    Icons.menu_book,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    result['subject_name'] ?? 'Tidak Ada Mata Pelajaran',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Dikerjakan: ${_formatDate(result['completion_time'])}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Container(
                width: double.infinity,
                height: 6,
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (score / 100).clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: scoreColor,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Tanggal tidak valid';
    try {
      final date = DateTime.parse(dateString);
      final wib = date.add(const Duration(hours: 7));
      return '${wib.day.toString().padLeft(2, '0')}/'
             '${wib.month.toString().padLeft(2, '0')}/'
             '${wib.year} '
             '${wib.hour.toString().padLeft(2, '0')}:'
             '${wib.minute.toString().padLeft(2, '0')} WIB';
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }
}

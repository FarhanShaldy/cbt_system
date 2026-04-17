// ══════════════════════════════════════════════════════════════
// FILE   : subject_card.dart
// SECTION: Subject Card
// Fungsi : Card per mata pelajaran dengan icon dan score badge
// State  : Menerima data via constructor dari CourseListSection
// Methods: navigasi via context.go (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../../utils/icon_mapper.dart';

class SubjectCard extends StatelessWidget {
  final Map<String, dynamic> subject;
  final Map<String, dynamic>? progress;

  const SubjectCard({
    super.key,
    required this.subject,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final subjectId = subject['id'] as String;
    final iconName = subject['icon'] as String?;
    final IconData subjectIcon = SubjectIconMapper.getIconFromName(iconName);

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () {
          debugPrint('[StudentCourse] Tapped subject: $subjectId');
          context.go('/student/courses/$subjectId');
        },
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Row(
            children: [
              // Icon container di sisi kiri
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(
                  subjectIcon,
                  size: 32,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppTheme.spacingMd),
              // Informasi mata pelajaran
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject['name'] ?? 'Tanpa Nama',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingXs),
                    Row(
                      children: [
                        Icon(
                          Icons.menu_book,
                          size: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Mata Pelajaran',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Score badge di sisi kanan
              _ScoreBadge(
                score: progress?['average_score']?.toString(),
                status: progress?['status'] ?? 'not_started',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Private — hanya dipakai oleh SubjectCard di file ini
class _ScoreBadge extends StatelessWidget {
  final String? score;
  final String status;

  const _ScoreBadge({
    required this.status,
    this.score,
  });

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    String displayText;

    if (status == 'not_started') {
      backgroundColor =
          Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.12);
      textColor = Theme.of(context).colorScheme.onSurface;
      displayText = '-';
    } else if (status == 'all_missed') {
      backgroundColor =
          Theme.of(context).colorScheme.error.withValues(alpha: 0.35);
      textColor = Theme.of(context).colorScheme.error;
      displayText = '0';
    } else if (status == 'has_score' && score != null) {
      final scoreValue = double.tryParse(score!);
      if (scoreValue == null || scoreValue.isNaN) {
        backgroundColor =
            Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.12);
        textColor = Theme.of(context).colorScheme.onSurface;
        displayText = '-';
      // Catatan: score di sini adalah rata-rata per mata pelajaran — tidak ada field `passed` di level ini.
      // Threshold numerik disengaja; untuk individual exam result, gunakan ScoreHelper.
      } else if (scoreValue >= 80) {
        backgroundColor = Colors.green.withValues(alpha: 0.35);
        textColor = Colors.green.shade600;
        displayText = score!;
      } else if (scoreValue >= 75) {
        backgroundColor = Colors.amber.withValues(alpha: 0.35);
        textColor = Colors.amber.shade700;
        displayText = score!;
      } else {
        backgroundColor =
            Theme.of(context).colorScheme.error.withValues(alpha: 0.35);
        textColor = Theme.of(context).colorScheme.error;
        displayText = score!;
      }
    } else {
      backgroundColor =
          Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.12);
      textColor =
          Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35);
      displayText = '-';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        displayText,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

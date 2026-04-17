// ══════════════════════════════════════════════════════════════
// FILE   : completed_exam_card.dart
// SECTION: Exam List > Completed Exam Card
// Fungsi : Menampilkan card ujian yang sudah dikerjakan siswa,
//          beserta score badge, progress bar, dan tanggal pengerjaan
// State  : — (menerima data exam via constructor)
// Methods: StudentSubjectDetailNotifier.getScoreColor() (static)
//          StudentSubjectDetailNotifier.formatDate() (static)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../../../../utils/score_helper.dart';
import '../../student_subject_detail_notifier.dart';

class CompletedExamCard extends ConsumerWidget {
  final Map<String, dynamic> exam;

  const CompletedExamCard({super.key, required this.exam});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = (exam['student_results'] as List).first as Map<String, dynamic>;
    final bool? passed = result['passed'] as bool?;
    final scoreColor = StudentSubjectDetailNotifier.getScoreColor(passed);
    final examType = exam['exam_types'];
    final subject = exam['subjects'];
    final completionTime = result['completion_time']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: [
          BoxShadow(
            color: AppTheme.materialBlack.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          final rawId = result['id'];
          if (rawId == null) return;
          final resultId = rawId.toString();
          debugPrint('[StudentSubjectDetail] Navigate to result: $resultId');
          context.go('/student/result/$resultId');
        },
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
                      exam['title'] as String? ?? 'Ujian Tanpa Judul',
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
                      ScoreHelper.formatScore(result['percentage']),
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
                    (subject as Map<String, dynamic>?)?['name'] as String? ?? 'Tidak Ada Mata Pelajaran',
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
                    Icons.timer_outlined,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${(examType as Map<String, dynamic>?)?['duration_minutes'] ?? 0} menit',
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
                    'Dikerjakan: ${StudentSubjectDetailNotifier.formatDate(completionTime)}',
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
                  widthFactor: (result['percentage'] ?? 0).toDouble() / 100,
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
}

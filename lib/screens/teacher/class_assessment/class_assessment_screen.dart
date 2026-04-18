// ══════════════════════════════════════════════════════════════
// FILE   : class_assessment_screen.dart
// Route  : /teacher/subjects/:subjectId/classes/:classId
// Fungsi : Daftar penilaian (ujian + rata-rata) untuk mapel+kelas
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'class_assessment_notifier.dart';
import 'sections/exam_score_card.dart';

class ClassAssessmentScreen extends ConsumerWidget {
  final String subjectId;
  final String classId;
  final String subjectName;
  final String className;
  final int? gradeLevel;

  const ClassAssessmentScreen({
    super.key,
    required this.subjectId,
    required this.classId,
    required this.subjectName,
    required this.className,
    this.gradeLevel,
  });

  String get _classLabel =>
      gradeLevel != null ? '$gradeLevel $className' : className;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = ClassAssessmentParams(
        subjectId: subjectId, classId: classId);
    final state = ref.watch(classAssessmentProvider(params));
    final notifier = ref.read(classAssessmentProvider(params).notifier);

    final appBar = AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Daftar Penilaian Kelas',
              style: TextStyle(fontSize: 16)),
          Text(
            '$subjectName — $_classLabel',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
      backgroundColor: AppTheme.primaryBlue,
      foregroundColor: AppTheme.pureWhite,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh',
          onPressed: notifier.refresh,
        ),
      ],
    );

    final body = _AssessmentBody(
      state: state,
      notifier: notifier,
      subjectName: subjectName,
      classLabel: _classLabel,
    );

    return ResponsiveLayoutWrapper(
      mobileChild: Scaffold(appBar: appBar, body: body),
      webChild: Scaffold(appBar: appBar, body: body),
    );
  }
}

// ─── Body ────────────────────────────────────────────────────

class _AssessmentBody extends StatelessWidget {
  final ClassAssessmentState state;
  final ClassAssessmentNotifier notifier;
  final String subjectName;
  final String classLabel;

  const _AssessmentBody({
    required this.state,
    required this.notifier,
    required this.subjectName,
    required this.classLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return _buildError(context);
    }

    return Column(
      children: [
        // ── Summary card ──────────────────────────────────────
        _SummaryCard(state: state, subjectName: subjectName,
            classLabel: classLabel),

        // ── Exam list ─────────────────────────────────────────
        Expanded(
          child: state.exams.isEmpty
              ? _buildEmpty(context)
              : ListView.builder(
                  padding: const EdgeInsets.all(AppTheme.spacingMd),
                  itemCount: state.exams.length,
                  itemBuilder: (_, i) => Padding(
                    padding:
                        const EdgeInsets.only(bottom: AppTheme.spacingMd),
                    child: ExamScoreCard(exam: state.exams[i]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.assignment_outlined,
              size: 64,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.4)),
          const SizedBox(height: 16),
          Text(
            'Belum ada ujian untuk kelas ini.',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ujian yang dibuat untuk $subjectName · $classLabel\nakan muncul di sini.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline,
              size: 64, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: 16),
          Text('Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  )),
          const SizedBox(height: 8),
          Text(state.errorMessage!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: notifier.refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}

// ─── Summary Card ─────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final ClassAssessmentState state;
  final String subjectName;
  final String classLabel;

  const _SummaryCard({
    required this.state,
    required this.subjectName,
    required this.classLabel,
  });

  Color _avgColor(double? v) {
    if (v == null) return AppTheme.navyDarkGray;
    if (v >= 80) return AppTheme.materialGreen;
    if (v >= 60) return AppTheme.materialOrange;
    return AppTheme.materialRed;
  }

  @override
  Widget build(BuildContext context) {
    final avg = state.overallAverage;
    final avgColor = _avgColor(avg);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(AppTheme.spacingMd),
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryBlue,
            AppTheme.primaryBlue.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryBlue.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Subject + class labels
          Row(
            children: [
              const Icon(Icons.menu_book_outlined,
                  color: AppTheme.pureWhite, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  subjectName,
                  style: const TextStyle(
                      color: AppTheme.pureWhite,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              const Icon(Icons.class_outlined,
                  color: AppTheme.pureWhite, size: 16),
              const SizedBox(width: 6),
              Text(
                classLabel,
                style: const TextStyle(
                    color: AppTheme.pureWhite, fontSize: 13),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 16),

          // Stats row
          Row(
            children: [
              // Overall average — prominent
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Rata-rata Keseluruhan',
                      style: TextStyle(
                          color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: avgColor.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(8),
                        border:
                            Border.all(color: avgColor.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        avg == null ? '—' : avg.toStringAsFixed(1),
                        style: TextStyle(
                          color: avg == null
                              ? Colors.white70
                              : AppTheme.pureWhite,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Total exams + students
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _StatBadge(
                    icon: Icons.quiz_outlined,
                    value: '${state.totalExams}',
                    label: 'Ujian',
                  ),
                  const SizedBox(height: 8),
                  _StatBadge(
                    icon: Icons.people_outline,
                    value: '${state.totalStudents}',
                    label: 'Siswa',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatBadge(
      {required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.pureWhite),
          const SizedBox(width: 6),
          Text(
            '$value $label',
            style: const TextStyle(
                color: AppTheme.pureWhite,
                fontSize: 12,
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

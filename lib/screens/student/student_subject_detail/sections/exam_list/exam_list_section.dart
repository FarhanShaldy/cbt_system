// ══════════════════════════════════════════════════════════════
// FILE   : exam_list_section.dart
// SECTION: Exam List
// Fungsi : Menampilkan daftar ujian dalam ListView.builder,
//          dispatch ke CompletedExamCard atau IncompleteExamCard
//          berdasarkan keberadaan student_results
// State  : StudentSubjectDetailState via studentSubjectDetailProvider
// Note   : subjectId via constructor karena provider adalah family (butuh key).
//          Bukan prop drilling — ini adalah family provider key, bukan state.
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../student_subject_detail_notifier.dart';
import 'completed_exam_card.dart';
import 'incomplete_exam_card.dart';

class ExamListSection extends ConsumerWidget {
  final String subjectId;

  const ExamListSection({super.key, required this.subjectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentSubjectDetailProvider(subjectId));

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.exams.length,
      itemBuilder: (context, index) {
        final exam = state.exams[index];
        final hasResults = exam['student_results'] != null &&
            (exam['student_results'] as List).isNotEmpty;
        if (hasResults) {
          return CompletedExamCard(exam: exam);
        } else {
          return IncompleteExamCard(exam: exam);
        }
      },
    );
  }
}

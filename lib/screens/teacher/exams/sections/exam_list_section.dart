// ══════════════════════════════════════════════════════════════
// FILE   : exam_list_section.dart
// SECTION: Exam List
// Fungsi : ListView exam cards dengan pull-to-refresh
// State  : ExamsState via examsProvider
// Methods: refresh()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exams_notifier.dart';
import 'exam_card.dart';

class ExamListSection extends ConsumerWidget {
  const ExamListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examsProvider);
    final notifier = ref.read(examsProvider.notifier);
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        itemCount: state.filteredExams.length,
        itemBuilder: (context, index) {
          final exam = state.filteredExams[index];
          return ExamCard(exam: exam, isSmallScreen: isSmallScreen);
        },
      ),
    );
  }
}

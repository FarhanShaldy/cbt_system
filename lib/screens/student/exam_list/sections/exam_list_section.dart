// ══════════════════════════════════════════════════════════════
// FILE   : exam_list_section.dart
// SECTION: Exam List
// Fungsi : ListView ujian yang tersedia setelah filter
// State  : ExamListState via examListProvider
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_list_notifier.dart';
import 'exam_card.dart';

class ExamListSection extends ConsumerWidget {
  const ExamListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examListProvider);

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.filteredExams.length,
      itemBuilder: (context, index) {
        return ExamCard(exam: state.filteredExams[index]);
      },
    );
  }
}

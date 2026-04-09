// ══════════════════════════════════════════════════════════════
// FILE   : exam_type_filter_dialog.dart
// Fungsi : Dialog pilih jenis ujian untuk filter hasil ujian
// State  : StudentResultsState via studentResultsProvider
// Methods: updateExamTypeFilter()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../student_results_notifier.dart';

void showExamTypeFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(studentResultsProvider);
  final notifier = ref.read(studentResultsProvider.notifier);

  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Pilih Jenis Ujian'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('Semua'),
              trailing: state.selectedExamTypeId.isEmpty
                  ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                  : null,
              onTap: () {
                notifier.updateExamTypeFilter('');
                Navigator.pop(context);
              },
            ),
            ...state.examTypes.map((examType) => ListTile(
                  title: Text(examType['name'] ?? 'Unknown'),
                  trailing: state.selectedExamTypeId == examType['id']
                      ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                      : null,
                  onTap: () {
                    notifier.updateExamTypeFilter(
                        examType['id'] as String? ?? '');
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    ),
  );
}

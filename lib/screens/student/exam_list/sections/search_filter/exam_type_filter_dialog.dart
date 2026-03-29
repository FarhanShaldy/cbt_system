// ══════════════════════════════════════════════════════════════
// FILE   : exam_type_filter_dialog.dart
// Fungsi : Dialog pilih jenis ujian untuk filter exam list
// State  : ExamListState via examListProvider
// Methods: updateSelectedExamType()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_list_notifier.dart';

void showExamTypeFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examListProvider);
  final notifier = ref.read(examListProvider.notifier);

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
              trailing: state.selectedExamType == 'Semua'
                  ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                  : null,
              onTap: () {
                notifier.updateSelectedExamType('Semua');
                Navigator.pop(context);
              },
            ),
            ...state.examTypes.map((examType) => ListTile(
                  title: Text(examType['name'] ?? 'Unknown'),
                  trailing: state.selectedExamType == examType['name']
                      ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                      : null,
                  onTap: () {
                    notifier.updateSelectedExamType(
                        examType['name'] as String? ?? 'Semua');
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    ),
  );
}

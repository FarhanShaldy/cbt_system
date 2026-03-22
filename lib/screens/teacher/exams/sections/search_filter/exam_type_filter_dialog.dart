// ══════════════════════════════════════════════════════════════
// FILE   : exam_type_filter_dialog.dart
// SECTION: Filter Dialog — Jenis Ujian
// Fungsi : Dialog pilih filter jenis ujian
// State  : ExamsState via examsProvider
// Methods: updateSelectedExamType()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exams_notifier.dart';

void showExamTypeFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examsProvider);
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Pilih Jenis Ujian'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            RadioListTile<String>(
              title: const Text('Semua'),
              value: 'Semua',
              groupValue: state.selectedExamType,
              onChanged: (value) {
                ref
                    .read(examsProvider.notifier)
                    .updateSelectedExamType(value!);
                Navigator.pop(context);
              },
            ),
            ...state.examTypes.map((examType) => RadioListTile<String>(
                  title: Text(examType['name'] ?? ''),
                  value: examType['name']?.toString() ?? '',
                  groupValue: state.selectedExamType,
                  onChanged: (value) {
                    ref
                        .read(examsProvider.notifier)
                        .updateSelectedExamType(value!);
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// FILE   : subject_filter_dialog.dart
// SECTION: Filter Dialog — Mata Pelajaran
// Fungsi : Dialog pilih filter mata pelajaran
// State  : ExamsState via examsProvider
// Methods: updateSelectedSubject()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exams_notifier.dart';

void showSubjectFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examsProvider);
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Pilih Mata Pelajaran'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            RadioListTile<String>(
              title: const Text('Semua'),
              value: 'Semua',
              groupValue: state.selectedSubject,
              onChanged: (value) {
                ref.read(examsProvider.notifier).updateSelectedSubject(value!);
                Navigator.pop(context);
              },
            ),
            ...state.subjects.map((subject) => RadioListTile<String>(
                  title: Text(subject['name'] ?? ''),
                  value: subject['name']?.toString() ?? '',
                  groupValue: state.selectedSubject,
                  onChanged: (value) {
                    ref
                        .read(examsProvider.notifier)
                        .updateSelectedSubject(value!);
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

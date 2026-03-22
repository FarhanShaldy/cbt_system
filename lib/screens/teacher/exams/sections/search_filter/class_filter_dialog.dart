// ══════════════════════════════════════════════════════════════
// FILE   : class_filter_dialog.dart
// SECTION: Filter Dialog — Kelas
// Fungsi : Dialog pilih filter kelas
// State  : ExamsState via examsProvider
// Methods: updateSelectedClass()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exams_notifier.dart';

void showClassFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examsProvider);
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Pilih Kelas'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            RadioListTile<String>(
              title: const Text('Semua'),
              value: 'Semua',
              groupValue: state.selectedClass,
              onChanged: (value) {
                ref.read(examsProvider.notifier).updateSelectedClass(value!);
                Navigator.pop(context);
              },
            ),
            ...state.classes.map((classItem) => RadioListTile<String>(
                  title: Text(classItem['name'] ?? ''),
                  value: classItem['name']?.toString() ?? '',
                  groupValue: state.selectedClass,
                  onChanged: (value) {
                    ref
                        .read(examsProvider.notifier)
                        .updateSelectedClass(value!);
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

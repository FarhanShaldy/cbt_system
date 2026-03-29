// ══════════════════════════════════════════════════════════════
// FILE   : subject_filter_dialog.dart
// Fungsi : Dialog pilih mata pelajaran untuk filter exam list
// State  : ExamListState via examListProvider
// Methods: updateSelectedSubject()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_list_notifier.dart';

void showSubjectFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examListProvider);
  final notifier = ref.read(examListProvider.notifier);

  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Pilih Mata Pelajaran'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('Semua'),
              trailing: state.selectedSubject == 'Semua'
                  ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                  : null,
              onTap: () {
                notifier.updateSelectedSubject('Semua');
                Navigator.pop(context);
              },
            ),
            ...state.subjects.map((subject) => ListTile(
                  title: Text(subject['name'] ?? 'No Name'),
                  trailing: state.selectedSubject == subject['name']
                      ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                      : null,
                  onTap: () {
                    notifier.updateSelectedSubject(
                        subject['name'] as String? ?? 'Semua');
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    ),
  );
}

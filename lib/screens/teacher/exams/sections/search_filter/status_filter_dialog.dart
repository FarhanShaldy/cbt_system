// ══════════════════════════════════════════════════════════════
// FILE   : status_filter_dialog.dart
// SECTION: Filter Dialog — Status
// Fungsi : Dialog pilih filter status ujian
// State  : ExamsState via examsProvider
// Methods: updateSelectedStatus()
// Note   : value = DB value (status['id']), label = display (status['name'])
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exams_notifier.dart';

void showStatusFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examsProvider);
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Pilih Status'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: state.statuses
              .map((status) => RadioListTile<String>(
                    title: Text(status['name'] ?? ''),
                    value: status['id']?.toString() ?? '',   // DB value
                    groupValue: state.selectedStatus,
                    onChanged: (value) {
                      ref
                          .read(examsProvider.notifier)
                          .updateSelectedStatus(value!);
                      Navigator.pop(context);
                    },
                  ))
              .toList(),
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

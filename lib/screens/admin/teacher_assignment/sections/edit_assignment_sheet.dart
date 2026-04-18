// ══════════════════════════════════════════════════════════════
// FILE   : edit_assignment_sheet.dart
// Fungsi : Bottom sheet edit assignment per guru
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../teacher_assignment_notifier.dart';
import 'add_assignment_sheet.dart';

class EditAssignmentSheet extends ConsumerWidget {
  final Map<String, dynamic> teacherGroup;

  const EditAssignmentSheet({super.key, required this.teacherGroup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teacherName =
        (teacherGroup['teacher'] as Map)['full_name'] as String? ??
            'Guru';
    final teacherId = teacherGroup['teacher_id'] as String;
    final assignments = teacherGroup['assignments'] as List<Map<String, dynamic>>;

    // Group assignments by subject for display
    final bySubject = <String, List<Map<String, dynamic>>>{};
    for (final a in assignments) {
      final subjectId = a['subject_id'] as String;
      bySubject.putIfAbsent(subjectId, () => []).add(a);
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Penugasan: $teacherName',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (assignments.isEmpty)
              const Text('Belum ada penugasan untuk guru ini.')
            else
              ...bySubject.entries.map((entry) {
                final subjectName = (bySubject[entry.key]!.first['subjects']
                        as Map)['name'] as String? ??
                    '';
                final classes = entry.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(subjectName,
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: classes
                          .map((a) => Chip(
                                label: Text(
                                  (a['classes'] as Map?)?['name'] as String? ?? '',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                deleteIcon:
                                    const Icon(Icons.close, size: 14),
                                onDeleted: () async {
                                  final confirmed =
                                      await showDialog<bool>(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: const Text(
                                          'Hapus Penugasan'),
                                      content: Text(
                                          'Hapus "$subjectName — ${(a['classes'] as Map?)?['name'] as String? ?? ''}" dari penugasan $teacherName?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(
                                                  context, false),
                                          child: const Text('Batal'),
                                        ),
                                        ElevatedButton(
                                          style: ElevatedButton
                                              .styleFrom(
                                            backgroundColor:
                                                AppTheme.materialRed,
                                            foregroundColor:
                                                AppTheme.pureWhite,
                                          ),
                                          onPressed: () =>
                                              Navigator.pop(
                                                  context, true),
                                          child: const Text('Hapus'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmed == true &&
                                      context.mounted) {
                                    await ref
                                        .read(teacherAssignmentProvider
                                            .notifier)
                                        .removeAssignment(
                                          teacherId: teacherId,
                                          classId:
                                              a['class_id'] as String,
                                          subjectId:
                                              a['subject_id'] as String,
                                        );
                                    if (context.mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  }
                                },
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                  ],
                );
              }),
            const Divider(),
            TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Tambah Penugasan'),
              onPressed: () {
                Navigator.of(context).pop();
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => AddAssignmentSheet(
                    preFilledTeacherId: teacherId,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

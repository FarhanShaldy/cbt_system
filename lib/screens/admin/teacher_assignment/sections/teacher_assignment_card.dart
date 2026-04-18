// ══════════════════════════════════════════════════════════════
// FILE   : teacher_assignment_card.dart
// Fungsi : Card untuk satu guru dengan daftar penugasannya
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import 'edit_assignment_sheet.dart';

class TeacherAssignmentCard extends ConsumerWidget {
  final Map<String, dynamic> teacherGroup;

  const TeacherAssignmentCard({super.key, required this.teacherGroup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teacher = (teacherGroup['teacher'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final teacherName = teacher['full_name'] as String? ?? 'Guru';
    final rawAssignments = teacherGroup['assignments'] as List? ?? const [];
    final assignments = rawAssignments
        .whereType<Map<String, dynamic>>()
        .toList();

    // Group assignments by subject_id for display
    final bySubject = <String, Map<String, dynamic>>{};
    final classesBySubject = <String, List<String>>{};
    for (final a in assignments) {
      final subjectId = (a['subject_id'] as String?) ?? '';
      if (subjectId.isEmpty) continue;
      if (!bySubject.containsKey(subjectId)) {
        bySubject[subjectId] = a['subjects'] as Map<String, dynamic>? ?? {};
        classesBySubject[subjectId] = [];
      }
      classesBySubject[subjectId]!
          .add((a['classes'] as Map?)?['name'] as String? ?? '');
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                    child: Icon(Icons.person_outline)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    teacherName,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => EditAssignmentSheet(
                        teacherGroup: teacherGroup),
                  ),
                ),
              ],
            ),
            if (assignments.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Belum ada penugasan',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontStyle: FontStyle.italic),
                ),
              )
            else ...[
              const SizedBox(height: 12),
              ...bySubject.entries.map((entry) {
                final subjectName =
                    entry.value['name'] as String? ?? '';
                final classNames =
                    classesBySubject[entry.key] ?? [];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(subjectName,
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: classNames
                            .map((name) => Chip(
                                  label: Text(name,
                                      style: const TextStyle(
                                          fontSize: 11)),
                                  visualDensity:
                                      VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize
                                          .shrinkWrap,
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

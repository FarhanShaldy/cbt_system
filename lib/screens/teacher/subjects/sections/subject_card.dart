// ══════════════════════════════════════════════════════════════
// FILE   : subject_card.dart
// Fungsi : Card satu mata pelajaran + daftar kelas yang diajar
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';

class SubjectCard extends StatelessWidget {
  final Map<String, dynamic> subject;

  const SubjectCard({super.key, required this.subject});

  @override
  Widget build(BuildContext context) {
    final name = subject['name'] as String? ?? '';
    final classes =
        (subject['classes'] as List<Map<String, dynamic>>?) ?? [];
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () => context.push(
          '/teacher/subjects/${subject['id']}',
          extra: subject,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      AppTheme.materialGreen.withValues(alpha: 0.15),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: AppTheme.materialGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.materialGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${classes.length} kelas',
                    style: const TextStyle(
                      color: AppTheme.materialGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Metadata row
            Row(
              children: [
                Icon(Icons.class_outlined,
                    size: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  'Kelas yang diajar:',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Kelas chips
            if (classes.isEmpty)
              Text(
                'Belum ada kelas',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: classes.map((c) {
                  final gradeLevel = c['grade_level']?.toString() ?? '';
                  final className = (c['name'] as String?) ?? '';
                  final label = gradeLevel.isNotEmpty
                      ? '$gradeLevel $className'
                      : className;
                  return Chip(
                    label: Text(label,
                        style: const TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  );
                }).toList(),
              ),

            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Lihat detail',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.primaryBlue,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward_ios,
                    size: 12, color: AppTheme.primaryBlue),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}

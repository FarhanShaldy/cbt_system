// ══════════════════════════════════════════════════════════════
// FILE   : class_item_card.dart
// Fungsi : Card satu kelas di Subject Detail, tappable → Class Assessment
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';

class ClassItemCard extends StatelessWidget {
  final Map<String, dynamic> cls;
  final String subjectId;
  final String subjectName;

  const ClassItemCard({
    super.key,
    required this.cls,
    required this.subjectId,
    required this.subjectName,
  });

  @override
  Widget build(BuildContext context) {
    final className = cls['name'] as String? ?? '';
    final gradeLevel = cls['grade_level'];
    final classId = cls['id'] as String? ?? '';
    final gradeLevelStr = gradeLevel?.toString() ?? '';
    final label =
        gradeLevelStr.isNotEmpty ? '$gradeLevelStr $className' : className;

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () => context.push(
          '/teacher/subjects/$subjectId/classes/$classId',
          extra: {
            'subjectName': subjectName,
            'className': className,
            'gradeLevel': gradeLevel,
          },
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppTheme.materialGreen,
                child: Text(
                  gradeLevelStr.isNotEmpty ? gradeLevelStr : className[0],
                  style: const TextStyle(
                    color: AppTheme.pureWhite,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Tap untuk lihat penilaian',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios,
                  size: 16, color: AppTheme.navyDarkGray),
            ],
          ),
        ),
      ),
    );
  }
}

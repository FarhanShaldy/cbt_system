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
  final double? overallAverage;

  const ClassItemCard({
    super.key,
    required this.cls,
    required this.subjectId,
    required this.subjectName,
    this.overallAverage,
  });

  Color _avgColor(double? v) {
    if (v == null) return AppTheme.navyDarkGray;
    if (v >= 80) return AppTheme.materialGreen;
    if (v >= 60) return AppTheme.materialOrange;
    return AppTheme.materialRed;
  }


  @override
  Widget build(BuildContext context) {
    final className = cls['name'] as String? ?? '';
    final classId = cls['id'] as String? ?? '';
     final avgColor = _avgColor(overallAverage);


    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () => context.push(
          '/teacher/subjects/$subjectId/classes/$classId',
          extra: {
            'subjectName': subjectName,
            'className': className,
            'gradeLevel': null,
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
                  className.isNotEmpty ? className[0] : '?',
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
                      className,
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
              if (overallAverage != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                  color: avgColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    overallAverage != null
                        ? 'Rata-rata: ${overallAverage?.toStringAsFixed(2)}'
                        : 'Belum ada nilai',
                    style: TextStyle(
                      color: avgColor,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              const Icon(Icons.arrow_forward_ios,
                  size: 16, color: AppTheme.navyDarkGray),
            ],
          ),
        ),
      ),
    );
  }
}

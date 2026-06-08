// ══════════════════════════════════════════════════════════════
// FILE   : subject_detail_screen.dart
// Route  : /teacher/subjects/:subjectId
// Fungsi : Detail mata pelajaran + daftar kelas yang diajar
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../services/teacher/teacher_assessment_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'sections/class_item_card.dart';

class SubjectDetailScreen extends StatelessWidget {
  final String subjectId;
  final Map<String, dynamic>? subject; // passed via GoRouter extra

  const SubjectDetailScreen({
    super.key,
    required this.subjectId,
    this.subject,
  });

  @override
  Widget build(BuildContext context) {
    final name = subject?['name'] as String? ?? 'Mata Pelajaran';
    final classes = (subject?['classes'] as List<Map<String, dynamic>>?)
            ?.cast<Map<String, dynamic>>() ??
        <Map<String, dynamic>>[];
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    final appBar = AppBar(
      title: const Text('Detail Mata Pelajaran'),
      backgroundColor: AppTheme.primaryBlue,
      foregroundColor: AppTheme.pureWhite,
    );

    final body = _SubjectDetailBody(
      subjectId: subjectId,
      subjectName: name,
      initial: initial,
      classes: classes,
    );

    return ResponsiveLayoutWrapper(
      mobileChild: Scaffold(appBar: appBar, body: body),
      webChild: Scaffold(appBar: appBar, body: body),
    );
  }
}

// ─── Body ────────────────────────────────────────────────────

class _SubjectDetailBody extends StatelessWidget {
  final String subjectId;
  final String subjectName;
  final String initial;
  final List<Map<String, dynamic>> classes;

  const _SubjectDetailBody({
    required this.subjectId,
    required this.subjectName,
    required this.initial,
    required this.classes,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      children: [
        // ── Subject header card ───────────────────────────────
        Card(
          elevation: AppTheme.elevationSm,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor:
                      AppTheme.materialGreen.withValues(alpha: 0.15),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: AppTheme.materialGreen,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subjectName,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Mata Pelajaran',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.materialGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${classes.length} kelas',
                    style: const TextStyle(
                      color: AppTheme.materialGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // ── Section label ─────────────────────────────────────
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Row(
            children: [
              const Icon(Icons.class_outlined,
                  size: 16, color: AppTheme.primaryBlue),
              const SizedBox(width: 6),
              Text(
                'Kelas yang Diajar',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppTheme.primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),

        // ── Class list ────────────────────────────────────────
        if (classes.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  Icon(Icons.class_outlined,
                      size: 48,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.4)),
                  const SizedBox(height: 12),
                  Text(
                    'Belum ada kelas yang diajar.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          )
        else
          FutureBuilder<List<Map<String, dynamic>>>(
            future: Future.wait(classes.map((cls) async {
              final result = await TeacherAssessmentService.getClassAssessment(
                subjectId: subjectId,
                classId: cls['id'],
              );
              return {
                'class': cls,
                'overallAverage': result['overall_average'] as double?,
              };
            })),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              
              if (snapshot.hasError) {
                return Center(
                  child: Text('Error: ${snapshot.error}'),
                );
              }
              
              if (!snapshot.hasData) {
                return const SizedBox.shrink();
              }
              
              final classDataList = snapshot.data!;
              return Column(
                children: classDataList.map((data) {
                  final cls = data['class'] as Map<String, dynamic>;
                  final overallAverage = data['overallAverage'] as double?;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppTheme.spacingMd),
                    child: ClassItemCard(
                      cls: cls,
                      subjectId: subjectId,
                      subjectName: subjectName,
                      overallAverage: overallAverage,
                    ),
                  );
                }).toList(),
              );
            },
          ),
      ],
    );
  }
}

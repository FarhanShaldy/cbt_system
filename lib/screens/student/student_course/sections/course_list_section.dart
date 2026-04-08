// ══════════════════════════════════════════════════════════════
// FILE   : course_list_section.dart
// SECTION: Course List
// Fungsi : ListView mata pelajaran beserta progress siswa
// State  : StudentCourseState via studentCourseProvider
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../student_course_notifier.dart';
import 'subject_card.dart';

class CourseListSection extends ConsumerWidget {
  const CourseListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentCourseProvider);

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.subjects.length,
      itemBuilder: (context, index) {
        final subject = state.subjects[index];
        final subjectId = subject['id'] as String;
        return SubjectCard(
          subject: subject,
          progress: state.subjectProgress[subjectId],
        );
      },
    );
  }
}

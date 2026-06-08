// ══════════════════════════════════════════════════════════════
// FILE   : teacher_subject_service.dart
// DOMAIN : Teacher — mata pelajaran yang ditugaskan via teacher_courses
// Methods: getTeacherSubjects
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../services/teacher/teacher_assessment_service.dart';


class TeacherSubjectService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch semua mata pelajaran yang ditugaskan ke guru yang sedang login,
  /// dikelompokkan per mapel beserta daftar kelasnya.
  ///
  /// Return: List of {
  ///   id, name,
  ///   classes: [ {id, name, grade_level} ]
  /// }
  static Future<List<Map<String, dynamic>>> getTeacherSubjects() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final rows = await _supabase
          .from('teacher_courses')
          .select(
              'subject_id, class_id, subjects(id, name), classes(id, name, grade_level)')
          .eq('teacher_id', userId);
       // Ambil semua subject_id dari teacher_courses untuk guru ini

      // Group by subject_id
      final subjectMap = <String, Map<String, dynamic>>{};
      for (final row in (rows as List)) {
        final subjectId = row['subject_id'] as String? ?? '';
        if (subjectId.isEmpty) continue;

        final subjectRaw = row['subjects'] as Map?;
        final classRaw = row['classes'] as Map?;
        if (subjectRaw == null || classRaw == null) continue;

        if (!subjectMap.containsKey(subjectId)) {
          subjectMap[subjectId] = {
            'id': subjectId,
            'name': subjectRaw['name'] as String? ?? '',
            'classes': <Map<String, dynamic>>[],
          };
        }
        (subjectMap[subjectId]!['classes'] as List<Map<String, dynamic>>)
            .add(Map<String, dynamic>.from(classRaw));
      }

      // Sort classes inside each subject by grade_level then name
      for (final subject in subjectMap.values) {
        final classes = subject['classes'] as List<Map<String, dynamic>>;
        classes.sort((a, b) {
          final gradeA = a['grade_level'];
          final gradeB = b['grade_level'];
          int cmp = 0;
          if (gradeA is int && gradeB is int) {
            cmp = gradeA.compareTo(gradeB);
          }
          if (cmp != 0) return cmp;
          return ((a['name'] as String?) ?? '')
              .compareTo((b['name'] as String?) ?? '');
        });
      }
      final updatedResult = <Map<String, dynamic>>[];

      // Iterasi langsung ke dalam data mapel yang sudah terkelompok di subjectMap
      for (final entry in subjectMap.entries) {
        final subjectId = entry.key;
        final subjectData = entry.value;
        final classes = subjectData['classes'] as List<Map<String, dynamic>>;

        double sumOfClassAverages = 0.0;
        int qualifiedClassCount = 0;

        // Hitung rata-rata kelas murni milik subject_id saat ini
        for (final cls in classes) {
          final classId = cls['id'] as String;
          
          final classAssessment = await TeacherAssessmentService.getClassAssessment(
            subjectId: subjectId, // <-- Menggunakan ID mapel loop (Dinamis!)
            classId: classId,
          );

          final classOverallAvg = classAssessment['overall_average'] as double?;
          
          if (classOverallAvg != null) {
            sumOfClassAverages += classOverallAvg;
            qualifiedClassCount++;
          }
        }

        double subjectAverage = qualifiedClassCount > 0 
            ? sumOfClassAverages / qualifiedClassCount 
            : 0.0;

        updatedResult.add({
          'id': subjectData['id'],
          'name': subjectData['name'],
          'classes': subjectData['classes'],
          'average_score': subjectAverage > 0 ? subjectAverage : null,
        });
      }

      // Urutkan daftar nama mata pelajaran secara alfabetis (A-Z)
      updatedResult.sort((a, b) =>
          ((a['name'] as String?) ?? '').compareTo((b['name'] as String?) ?? ''));

      return updatedResult;

      
    } catch (e) {
      debugPrint('Error getting teacher subjects: $e');
      throw Exception('Gagal memuat data mata pelajaran');
    }
  }
}

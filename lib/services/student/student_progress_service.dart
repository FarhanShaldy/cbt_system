// ══════════════════════════════════════════════════════════════
// FILE   : student_progress_service.dart
// DOMAIN : Student — progres belajar & ujian per mata pelajaran
// Methods: getStudentProgress, getSubjectProgressSummary,
//          getExamsBySubject
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth_service.dart';

class StudentProgressService {
  static final _supabase = Supabase.instance.client;

  // Fetch progress keseluruhan siswa dari view student_progress
  static Future<Map<String, dynamic>?> getStudentProgress() async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    debugPrint('[StudentProgressService] getStudentProgress: $userId');

    final response = await _supabase
        .from('student_progress')
        .select()
        .eq('student_id', userId)
        .maybeSingle();

    if (response != null) {
      debugPrint('[StudentProgressService] average_score: ${response['average_score']}%');
    } else {
      debugPrint('[StudentProgressService] No progress data found');
    }

    return response;
  }

  // Fetch summary progres per mata pelajaran via RPC
  static Future<List<Map<String, dynamic>>> getSubjectProgressSummary() async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final response = await _supabase.rpc(
      'get_subject_progress_summary',
      params: {'p_student_id': userId},
    );

    return List<Map<String, dynamic>>.from(response);
  }

  // Fetch ujian per mata pelajaran beserta hasil siswa
  // Dipakai StudentSubjectDetailScreen
  static Future<List<Map<String, dynamic>>> getExamsBySubject(
      String subjectId) async {
    debugPrint('[StudentProgressService] getExamsBySubject: $subjectId');

    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final studentData = await _supabase
        .from('students')
        .select('class_id')
        .eq('user_id', user.id)
        .maybeSingle();

    if (studentData == null) {
      debugPrint('[StudentProgressService] Student not assigned to any class');
      return [];
    }

    final classId = studentData['class_id'];
    debugPrint('[StudentProgressService] class_id: $classId');

    final examsData = await _supabase
        .from('exams')
        .select('''
          id,
          title,
          start_time,
          end_time,
          exam_types!inner(id, name, duration_minutes),
          subjects!inner(id, name, icon)
        ''')
        .eq('subject_id', subjectId)
        .eq('class_id', classId)
        .order('start_time', ascending: false);

    debugPrint('[StudentProgressService] Found ${examsData.length} exams for subject');

    final examsWithResults = <Map<String, dynamic>>[];
    for (final exam in examsData) {
      final studentResult = await _supabase
          .from('student_results')
          .select()
          .eq('exam_id', exam['id'])
          .eq('student_id', user.id)
          .maybeSingle();

      examsWithResults.add({
        ...exam,
        'student_results': studentResult != null ? [studentResult] : [],
      });
    }

    return examsWithResults;
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : student_result_service.dart
// DOMAIN : Student — hasil ujian
// Methods: getExamResult, getCompletedExamResultIds,
//          getExamResultById, getStudentResults,
//          getRecentStudentResults
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth_service.dart';

class StudentResultService {
  static final _supabase = Supabase.instance.client;

  // Fetch hasil ujian berdasarkan examId (dipakai ExamResultScreen)
  static Future<Map<String, dynamic>?> getExamResult(String examId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final response = await _supabase
        .from('student_results')
        .select('''
          *,
          exams(title, subjects(name))
        ''')
        .eq('student_id', userId)
        .eq('exam_id', examId)
        .maybeSingle();

    return response;
  }

  // Batch-check ujian mana yang sudah dikerjakan
  // Return: Map examId → resultId
  static Future<Map<String, String>> getCompletedExamResultIds(
      List<String> examIds) async {
    if (examIds.isEmpty) return {};

    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    debugPrint('[StudentResultService] getCompletedExamResultIds: ${examIds.length} IDs');

    final response = await _supabase
        .from('student_results')
        .select('id, exam_id')
        .eq('student_id', userId)
        .inFilter('exam_id', examIds);

    return {
      for (final row in response as List<dynamic>)
        row['exam_id'] as String: row['id'] as String,
    };
  }

  // Fetch hasil ujian berdasarkan resultId (dipakai AnswerReview & ResultDetail)
  static Future<Map<String, dynamic>?> getExamResultById(
      String resultId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final response = await _supabase
        .from('student_results')
        .select('''
          *,
          exams(title, subject_id, end_time, status, subjects(name))
        ''')
        .eq('id', resultId)
        .eq('student_id', userId)
        .maybeSingle();

    debugPrint('[StudentResultService] getExamResultById: has end_time = ${response?['exams']?['end_time'] != null}');
    return response;
  }

  // Fetch semua hasil ujian siswa dengan flatten (dipakai StudentResultsScreen)
  static Future<List<Map<String, dynamic>>> getStudentResults() async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final response = await _supabase
        .from('student_results')
        .select('''
          *,
          exams!inner(
            title,
            end_time,
            subjects!inner(name),
            exam_types!inner(name),
            exam_type_id
          )
        ''')
        .eq('student_id', userId)
        .order('completion_time', ascending: false);

    return response.map((result) {
      final flat = Map<String, dynamic>.from(result);
      if (result['exams'] != null) {
        flat['exam_title'] = result['exams']['title'];
        flat['subject_name'] = result['exams']['subjects']['name'];
        flat['exam_type_name'] = result['exams']['exam_types']['name'];
      }
      return flat;
    }).toList();
  }

  // Fetch hasil ujian 3 hari terakhir dengan flatten (dipakai StudentDashboard)
  static Future<List<Map<String, dynamic>>> getRecentStudentResults() async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final response = await _supabase
        .from('student_results')
        .select('''
          *,
          exams!inner(
            title,
            end_time,
            subjects!inner(name),
            exam_types!inner(name),
            exam_type_id
          )
        ''')
        .eq('student_id', userId)
        .order('completion_time', ascending: false);

    final now = DateTime.now();
    final threeDaysAgo = now.subtract(const Duration(days: 3));

    final results = <Map<String, dynamic>>[];
    for (final result in response) {
      final flat = Map<String, dynamic>.from(result);
      if (result['exams'] != null) {
        flat['exam_title'] = result['exams']['title'];
        flat['subject_name'] = result['exams']['subjects']['name'];
        flat['exam_type_name'] = result['exams']['exam_types']['name'];
      }
      try {
        final endTime = DateTime.parse(result['exams']['end_time'] as String);
        if (endTime.isAfter(threeDaysAgo)) results.add(flat);
      } catch (_) {
        results.add(flat); // fallback: include jika parse gagal
      }
    }

    debugPrint('[StudentResultService] Recent results: ${results.length} (dari ${response.length})');
    return results;
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : teacher_exam_service.dart
// DOMAIN : Teacher — exam metadata CRUD + filter options
// Methods: getAllExams, getExamDetails, getFilterOptions,
//          createExam, updateExam, deleteExam
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../edge_function_service.dart';

class TeacherExamService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Fetch semua ujian milik teacher yang sedang login
  // Dipakai oleh: exams_notifier
  static Future<List<Map<String, dynamic>>> getAllExams() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            description,
            start_time,
            end_time,
            status,
            guard_mode,
            subjects(name),
            classes(name, grade_level),
            exam_types(name),
            created_at
          ''')
          .eq('created_by', userId)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting all exams: $e');
      throw Exception('Gagal memuat daftar ujian');
    }
  }

  // Fetch detail 1 ujian (superset fields untuk semua notifier)
  // Dipakai oleh: exam_detail_notifier, exam_edit_notifier, exam_monitor_notifier
  static Future<Map<String, dynamic>> getExamDetails(String examId) async {
    try {
      final response = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            description,
            start_time,
            end_time,
            status,
            randomize_questions,
            show_results_immediately,
            max_attempts,
            mc_weight,
            guard_mode,
            subject_id,
            class_id,
            exam_type_id,
            created_at,
            subjects(name),
            classes(name, grade_level),
            exam_types(name, duration_minutes)
          ''')
          .eq('id', examId)
          .single();

      return response;
    } catch (e) {
      debugPrint('Error getting exam details: $e');
      throw Exception('Gagal memuat detail ujian');
    }
  }

  // Fetch dropdown options — hanya mapel dan kelas sesuai penugasan guru ini
  // Return: subjects, classes, exam_types, classes_by_subject (map untuk cascading)
  static Future<Map<String, dynamic>> getFilterOptions() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Fetch teacher_courses untuk guru ini
      final courseRows = await _supabase
          .from('teacher_courses')
          .select('subject_id, class_id, subjects(id, name), classes(id, name, grade_level)')
          .eq('teacher_id', userId);

      // Fetch exam_types (tidak berubah)
      final examTypesRaw = await _supabase
          .from('exam_types')
          .select('id, name, duration_minutes')
          .order('name');

      // Deduplicate subjects
      final subjectMap = <String, Map<String, dynamic>>{};
      // Deduplicate classes
      final classMap = <String, Map<String, dynamic>>{};
      // classesBySubject: subject_id → list of class_id
      final classesBySubject = <String, List<String>>{};

      for (final row in (courseRows as List)) {
        final subjectId = row['subject_id'] as String? ?? '';
        final classId = row['class_id'] as String? ?? '';
        if (subjectId.isEmpty || classId.isEmpty) continue;

        final subjectRaw = row['subjects'] as Map?;
        final classRaw = row['classes'] as Map?;
        if (subjectRaw == null || classRaw == null) continue;

        subjectMap.putIfAbsent(subjectId, () => Map<String, dynamic>.from(subjectRaw));
        classMap.putIfAbsent(classId, () => Map<String, dynamic>.from(classRaw));
        classesBySubject.putIfAbsent(subjectId, () => []);
        if (!classesBySubject[subjectId]!.contains(classId)) {
          classesBySubject[subjectId]!.add(classId);
        }
      }

      final subjects = subjectMap.values.toList()
        ..sort((a, b) =>
            ((a['name'] as String?) ?? '').compareTo((b['name'] as String?) ?? ''));
      final classes = classMap.values.toList()
        ..sort((a, b) {
          final gradeA = a['grade_level'];
          final gradeB = b['grade_level'];
          int gradeComp = 0;
          if (gradeA is int && gradeB is int) {
            gradeComp = gradeA.compareTo(gradeB);
          } else if (gradeA is String && gradeB is String) {
            gradeComp = gradeA.compareTo(gradeB);
          }
          if (gradeComp != 0) return gradeComp;
          return ((a['name'] as String?) ?? '')
              .compareTo((b['name'] as String?) ?? '');
        });

      return {
        'subjects': subjects,
        'classes': classes,
        'classes_by_subject': classesBySubject,
        'exam_types':
            List<Map<String, dynamic>>.from(examTypesRaw as List),
      };
    } catch (e) {
      debugPrint('Error getting filter options: $e');
      throw Exception('Gagal memuat data dropdown');
    }
  }

  // Buat ujian baru + trigger notifikasi ke siswa
  // Dipakai oleh: exam_creation_notifier
  static Future<Map<String, dynamic>> createExam(
      Map<String, dynamic> examData) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final examWithCreator = {
        ...examData,
        'created_by': userId,
        'created_at': DateTime.now().toIso8601String(),
        'status': 'Active', // preserve behavior original — selalu Active saat create
      };

      final response = await _supabase
          .from('exams')
          .insert(examWithCreator)
          .select()
          .single();

      debugPrint('📤 Exam created successfully, notifying students...');
      EdgeFunctionService.notifyExamCreated(response);

      return response;
    } catch (e) {
      debugPrint('Error creating exam: $e');
      throw Exception('Gagal membuat ujian baru');
    }
  }

  // Update metadata ujian yang sudah ada
  // Dipakai oleh: exam_edit_notifier
  static Future<void> updateExam(
      String examId, Map<String, dynamic> examData) async {
    try {
      await _supabase.from('exams').update(examData).eq('id', examId);
    } catch (e) {
      debugPrint('Error updating exam: $e');
      throw Exception('Gagal memperbarui ujian');
    }
  }

  // Hapus ujian
  // Dipakai oleh: exam_detail_notifier
  static Future<void> deleteExam(String examId) async {
    try {
      await _supabase.from('exams').delete().eq('id', examId);
    } catch (e) {
      debugPrint('Error deleting exam: $e');
      throw Exception('Gagal menghapus ujian');
    }
  }
}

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

  // Fetch dropdown options untuk subjects, classes, exam_types
  // Dipakai oleh: exams_notifier, exam_creation_notifier, exam_edit_notifier
  static Future<Map<String, List<Map<String, dynamic>>>> getFilterOptions() async {
    try {
      final results = await Future.wait([
        _supabase.from('subjects').select('id, name').order('name'),
        _supabase
            .from('classes')
            .select('id, name, grade_level')
            .order('grade_level, name'),
        _supabase
            .from('exam_types')
            .select('id, name, duration_minutes')
            .order('name'),
      ]);

      return {
        'subjects': List<Map<String, dynamic>>.from(results[0] as List),
        'classes': List<Map<String, dynamic>>.from(results[1] as List),
        'exam_types': List<Map<String, dynamic>>.from(results[2] as List),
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

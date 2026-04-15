// ══════════════════════════════════════════════════════════════
// FILE   : admin_exam_service.dart
// DOMAIN : Exam Management
// Methods: getAllExams, getAllSubjects, getAllClasses
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminExamService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Get all exams with their related data for admin
  static Future<List<Map<String, dynamic>>> getAllExams() async {
    try {
      final exams = await _supabase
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
            created_at,
            updated_at,
            subjects!inner(name),
            classes!inner(name),
            exam_types!inner(name, duration_minutes),
            users!inner(full_name)
          ''')
          .order('created_at', ascending: false);

      List<Map<String, dynamic>> examsWithQuestionCount = [];

      for (final exam in exams) {
        final questionCount = await _supabase
            .from('questions')
            .select('id')
            .eq('exam_id', exam['id'])
            .count();

        examsWithQuestionCount.add({
          ...exam,
          'total_questions': questionCount.count,
          'subject_name': exam['subjects']?['name'] ?? 'No Subject',
          'class_name': exam['classes']?['name'] ?? 'No Class',
          'exam_type_name': exam['exam_types']?['name'] ?? 'No Type',
          'created_by_name': exam['users']?['full_name'] ?? 'Unknown',
        });
      }

      return examsWithQuestionCount;
    } catch (e) {
      debugPrint('Error fetching all exams: $e');
      return [];
    }
  }

  // Get all subjects for admin
  static Future<List<Map<String, dynamic>>> getAllSubjects() async {
    try {
      final subjects = await _supabase
          .from('subjects')
          .select('id, name, description, created_at')
          .order('name');

      return List<Map<String, dynamic>>.from(subjects);
    } catch (e) {
      debugPrint('Error fetching subjects: $e');
      return [];
    }
  }

  // Get all classes for admin
  static Future<List<Map<String, dynamic>>> getAllClasses() async {
    try {
      final classes = await _supabase
          .from('classes')
          .select('id, name, description, grade_level, created_at')
          .order('grade_level', ascending: true);

      return List<Map<String, dynamic>>.from(classes);
    } catch (e) {
      debugPrint('Error fetching classes: $e');
      return [];
    }
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : exam_lookup_service.dart
// DOMAIN : Shared Lookups (dipakai Student & Teacher)
// Methods: getExamDetails, getExamTypes, getSubjects, getSubjectById
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ExamLookupService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Get exam details with questions (dipakai student & teacher)
  static Future<Map<String, dynamic>> getExamDetails(String examId) async {
    try {
      final examResponse = await _supabase
          .from('exams')
          .select('''
            *,
            subjects(name),
            exam_types(name, duration_minutes)
          ''')
          .eq('id', examId)
          .single();

      final questionsResponse = await _supabase
          .from('questions')
          .select('''
            *,
            options(id, option_text, is_correct)
          ''')
          .eq('exam_id', examId)
          .order('question_number', ascending: true);

      return {
        ...examResponse,
        'questions': questionsResponse,
      };
    } catch (e) {
      debugPrint('Error getting exam details: $e');
      throw Exception('Gagal memuat detail ujian');
    }
  }

  // Get all exam types
  static Future<List<Map<String, dynamic>>> getExamTypes() async {
    try {
      final response = await _supabase
          .from('exam_types')
          .select('id, name')
          .order('name');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting exam types: $e');
      return [];
    }
  }

  // Get all subjects
  static Future<List<Map<String, dynamic>>> getSubjects() async {
    try {
      final response = await _supabase
          .from('subjects')
          .select('id, name, icon')
          .order('name');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting subjects: $e');
      return [];
    }
  }

  // Get single subject by ID
  static Future<Map<String, dynamic>?> getSubjectById(String subjectId) async {
    try {
      final response = await _supabase
          .from('subjects')
          .select('id, name, icon, description')
          .eq('id', subjectId)
          .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('Error getting subject by ID: $e');
      return null;
    }
  }
}

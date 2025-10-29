import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

class ExamService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Get available exams for student
  static Future<List<Map<String, dynamic>>> getAvailableExams() async {
    try {
      final userRole = await AuthService.getUserRole();
      if (userRole != 'Student') {
        throw Exception('Only students can access exams');
      }

      final studentClass = await AuthService.getStudentClass();
      if (studentClass == null) {
        throw Exception('Student not assigned to any class');
      }

      final response = await _supabase
          .from('exams')
          .select('''
            *,
            subjects(name),
            exam_types(name, duration_minutes)
          ''')
          .eq('class_id', studentClass['id'])
          .or('status.eq.Active,start_time.lt.${DateTime.now().toIso8601String()},end_time.gt.${DateTime.now().toIso8601String()}')
          .order('start_time', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting available exams: $e');
      throw Exception('Gagal memuat daftar ujian');
    }
  }

  // Get exam details with questions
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

      // Get questions with options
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

  // Start exam - create student exam session
  static Future<Map<String, dynamic>> startExam(String examId) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Check if exam is already started
      final existingSession = await _supabase
          .from('student_exam_sessions')
          .select()
          .eq('student_id', userId)
          .eq('exam_id', examId)
          .maybeSingle();

      if (existingSession != null) {
        return existingSession;
      }

      // Create new exam session
      final sessionData = {
        'student_id': userId,
        'exam_id': examId,
        'start_time': DateTime.now().toIso8601String(),
        'end_time': null,
        'status': 'In Progress',
        'is_flagged': false,
      };

      final response = await _supabase
          .from('student_exam_sessions')
          .insert(sessionData)
          .select()
          .single();

      return response;
    } catch (e) {
      debugPrint('Error starting exam: $e');
      throw Exception('Gagal memulai ujian');
    }
  }

  // Submit answer
  static Future<void> submitAnswer({
    required String examId,
    required String questionId,
    required String optionId,
  }) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      await _supabase.from('student_answers').upsert({
        'student_id': userId,
        'exam_id': examId,
        'question_id': questionId,
        'selected_option_id': optionId,
        'answer_time': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Error submitting answer: $e');
      throw Exception('Gagal menyimpan jawaban');
    }
  }

  // Get student's answers for an exam
  static Future<List<Map<String, dynamic>>> getStudentAnswers(String examId) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('student_answers')
          .select('''
            *,
            questions(question_number),
            options(option_text, is_correct)
          ''')
          .eq('student_id', userId)
          .eq('exam_id', examId)
          .order('question_number', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting student answers: $e');
      return [];
    }
  }

  // Finish exam
  static Future<void> finishExam(String examId) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Update exam session
      await _supabase
          .from('student_exam_sessions')
          .update({
            'end_time': DateTime.now().toIso8601String(),
            'status': 'Completed',
          })
          .eq('student_id', userId)
          .eq('exam_id', examId);

      // Trigger score calculation (this would call a Supabase Edge Function)
      await _supabase.rpc('fn_calculate_score', params: {
        'p_student_id': userId,
        'p_exam_id': examId,
      });
    } catch (e) {
      debugPrint('Error finishing exam: $e');
      throw Exception('Gagal menyelesaikan ujian');
    }
  }

  // Get exam results for student
  static Future<Map<String, dynamic>?> getExamResult(String examId) async {
    try {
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
    } catch (e) {
      debugPrint('Error getting exam result: $e');
      return null;
    }
  }

  // Get all exams for teacher/admin
  static Future<List<Map<String, dynamic>>> getAllExams() async {
    try {
      final userRole = await AuthService.getUserRole();
      if (userRole == null) throw Exception('User role not determined');

      final response = await _supabase
          .from('exams')
          .select('''
            *,
            subjects(name),
            exam_types(name, duration_minutes),
            classes(name),
            created_by(email)
          ''')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting all exams: $e');
      throw Exception('Gagal memuat daftar ujian');
    }
  }

  // Create new exam
  static Future<Map<String, dynamic>> createExam(Map<String, dynamic> examData) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final examWithCreator = {
        ...examData,
        'created_by': userId,
        'created_at': DateTime.now().toIso8601String(),
        'status': 'Active',
      };

      final response = await _supabase
          .from('exams')
          .insert(examWithCreator)
          .select()
          .single();

      return response;
    } catch (e) {
      debugPrint('Error creating exam: $e');
      throw Exception('Gagal membuat ujian baru');
    }
  }

  // Monitor active exam sessions (for teachers/admins)
  static Stream<List<Map<String, dynamic>>> monitorActiveExam(String examId) {
    return _supabase
        .from('student_exam_sessions')
        .stream(primaryKey: ['id'])
        .eq('exam_id', examId)
        .order('start_time', ascending: false);
  }

  // Get exam statistics
  static Future<Map<String, dynamic>> getExamStatistics(String examId) async {
    try {
      // Total participants
      final totalParticipants = await _supabase
          .from('student_exam_sessions')
          .select()
          .eq('exam_id', examId);

      // Completed participants
      final completedParticipants = await _supabase
          .from('student_exam_sessions')
          .select()
          .eq('exam_id', examId)
          .not('end_time', 'is', null);

      // Average score
      final avgScoreResult = await _supabase
          .from('student_results')
          .select('score')
          .eq('exam_id', examId);

      double avgScore = 0;
      if (avgScoreResult.isNotEmpty) {
        final totalScore = avgScoreResult.fold<int>(
            0, (sum, result) => sum + (result['score'] as int));
        avgScore = totalScore / avgScoreResult.length;
      }

      return {
        'total_participants': totalParticipants.length,
        'completed_participants': completedParticipants.length,
        'average_score': avgScore.toStringAsFixed(1),
      };
    } catch (e) {
      debugPrint('Error getting exam statistics: $e');
      return {
        'total_participants': 0,
        'completed_participants': 0,
        'average_score': '0.0',
      };
    }
  }
}
// ══════════════════════════════════════════════════════════════
// FILE   : admin_exam_detail_service.dart
// DOMAIN : Admin — detail & edit ujian
// Methods (detail): getExamWithDetails, getExamQuestions,
//                   getExamSessions, getExamResultStats, deleteExam
// Methods (edit)  : loadExamForEdit, loadSubjects, loadClasses,
//                   loadExamTypes, updateExam, updateQuestionsForExam
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminExamDetailService {
  static final _supabase = Supabase.instance.client;

  // ── Exam Detail ──────────────────────────────────────────────

  // Fetch data ujian beserta relasi (subjects, classes, exam_types, created_by)
  static Future<Map<String, dynamic>> getExamWithDetails(
      String examId) async {
    debugPrint('[AdminExamDetailService] getExamWithDetails: $examId');
    final result = await _supabase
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
          subjects(name),
          classes(name, grade_level),
          exam_types(name, duration_minutes),
          users!inner(full_name)
        ''')
        .eq('id', examId)
        .single();
    return Map<String, dynamic>.from(result);
  }

  // Fetch soal ujian beserta pilihan jawaban
  static Future<List<Map<String, dynamic>>> getExamQuestions(
      String examId) async {
    final result = await _supabase
        .from('questions')
        .select('''
          id,
          question_text,
          question_type,
          points,
          question_number,
          options(id, option_text, is_correct)
        ''')
        .eq('exam_id', examId)
        .order('question_number');
    return List<Map<String, dynamic>>.from(result);
  }

  // Fetch sesi ujian mahasiswa beserta data user dan hasil
  static Future<List<Map<String, dynamic>>> getExamSessions(
      String examId) async {
    final result = await _supabase
        .from('student_exam_sessions')
        .select('''
          id,
          student_id,
          start_time,
          end_time,
          status,
          remaining_time,
          is_flagged,
          violation_count,
          users!inner(full_name, email),
          student_results(score, percentage, grade, passed)
        ''')
        .eq('exam_id', examId)
        .order('start_time', ascending: false);

    final sessions = List<Map<String, dynamic>>.from(result);

    // Normalisasi student_results: Supabase kembalikan List (one-to-many),
    // ambil elemen pertama atau null — sama seperti TeacherSessionService.
    for (final session in sessions) {
      final raw = session['student_results'];
      if (raw is List && raw.isNotEmpty) {
        session['student_results'] = raw.first as Map<String, dynamic>;
      } else if (raw is! Map<String, dynamic>?) {
        session['student_results'] = null;
      }
    }

    return sessions;
  }

  // Fetch statistik hasil ujian (score, percentage) untuk kalkulasi rata-rata
  static Future<List<Map<String, dynamic>>> getExamResultStats(
      String examId) async {
    final result = await _supabase
        .from('student_results')
        .select('score, percentage')
        .eq('exam_id', examId);
    return List<Map<String, dynamic>>.from(result);
  }

  // Hapus ujian
  static Future<void> deleteExam(String examId) async {
    debugPrint('[AdminExamDetailService] deleteExam: $examId');
    await _supabase.from('exams').delete().eq('id', examId);
  }

  // ── Exam Edit ────────────────────────────────────────────────

  // Fetch data ujian untuk form edit (tanpa relasi subjects/classes/exam_types)
  static Future<Map<String, dynamic>> loadExamForEdit(String examId) async {
    debugPrint('[AdminExamDetailService] loadExamForEdit: $examId');
    final result = await _supabase.from('exams').select('''
      id, title, description, start_time, end_time, status,
      randomize_questions, show_results_immediately, mc_weight,
      guard_mode,
      subject_id, class_id, exam_type_id,
      subjects(name), classes(name, grade_level),
      exam_types(name, duration_minutes)
    ''').eq('id', examId).single();
    return Map<String, dynamic>.from(result);
  }

  // Fetch semua mata pelajaran untuk dropdown
  static Future<List<Map<String, dynamic>>> loadSubjects() async {
    final result = await _supabase
        .from('subjects')
        .select('id, name')
        .order('name');
    return List<Map<String, dynamic>>.from(result);
  }

  // Fetch semua kelas untuk dropdown
  static Future<List<Map<String, dynamic>>> loadClasses() async {
    final result = await _supabase
        .from('classes')
        .select('id, name, grade_level')
        .order('grade_level, name');
    return List<Map<String, dynamic>>.from(result);
  }

  // Fetch semua tipe ujian untuk dropdown
  static Future<List<Map<String, dynamic>>> loadExamTypes() async {
    final result = await _supabase
        .from('exam_types')
        .select('id, name, duration_minutes')
        .order('name');
    return List<Map<String, dynamic>>.from(result);
  }

  // Update data ujian
  static Future<void> updateExam(
      String examId, Map<String, dynamic> data) async {
    debugPrint('[AdminExamDetailService] updateExam: $examId');
    await _supabase.from('exams').update(data).eq('id', examId);
  }

  // Sync soal ujian: delete yang dihapus, update existing, insert baru
  static Future<void> updateQuestionsForExam(
    String examId, {
    required List<Map<String, dynamic>> mcQuestions,
    required List<Map<String, dynamic>> essayQuestions,
  }) async {
    debugPrint('[AdminExamDetailService] updateQuestionsForExam: $examId');

    // Step 1: Fetch id + question_number dari DB
    final existingQuestions = await _supabase
        .from('questions')
        .select('id, question_number')
        .eq('exam_id', examId);

    // Step 2: currentIds = semua id dari state (yang punya id)
    final currentIds = {
      ...mcQuestions
          .where((q) => q['id'] != null)
          .map((q) => q['id'] as String),
      ...essayQuestions
          .where((q) => q['id'] != null)
          .map((q) => q['id'] as String),
    };

    // Step 3: toDelete = DB ids yang tidak ada di currentIds
    final toDelete = (existingQuestions as List)
        .map((q) => q['id'] as String)
        .where((id) => !currentIds.contains(id))
        .toList();

    // Step 4: Soft-remove (hapus options, set exam_id = null)
    debugPrint('[AdminExamDetailService] toDelete: ${toDelete.length}');
    for (final id in toDelete) {
      await _supabase.from('options').delete().eq('question_id', id);
      await _supabase.from('questions').update({'exam_id': null}).eq('id', id);
    }

    // Step 5: existingMaxNumber — exclude toDelete
    final surviving = existingQuestions
        .where((q) => !toDelete.contains(q['id'] as String))
        .toList();
    final existingMaxNumber = surviving.isEmpty
        ? 0
        : surviving
            .map((q) => q['question_number'] as int? ?? 0)
            .reduce((a, b) => a > b ? a : b);

    // Step 6-9: Process MC lalu Essay
    final startNumber = existingMaxNumber + 1;
    await _processQuestionList(mcQuestions, 'MultipleChoice',
        examId: examId, startNumber: startNumber);

    final essayStart = startNumber + mcQuestions.length;
    await _processQuestionList(essayQuestions, 'Essay',
        examId: examId, startNumber: essayStart);
  }

  static Future<void> _processQuestionList(
    List<Map<String, dynamic>> questions,
    String questionType, {
    required String examId,
    int startNumber = 1,
  }) async {
    if (questions.isEmpty) return;
    debugPrint(
        '[AdminExamDetailService] Processing ${questions.length} $questionType questions');

    for (int i = 0; i < questions.length; i++) {
      final question = questions[i];

      if (question['id'] != null) {
        // UPDATE existing
        await _supabase.from('questions').update({
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
        }).eq('id', question['id']);

        final options = question['options'] as List?;
        if (options != null && options.isNotEmpty) {
          await _supabase
              .from('options')
              .delete()
              .eq('question_id', question['id']);
          for (final opt in options) {
            await _supabase.from('options').insert({
              'question_id': question['id'],
              'option_text': opt['option_text'],
              'is_correct': opt['is_correct'],
            });
          }
        }
      } else {
        // INSERT new
        final created = await _supabase.from('questions').insert({
          'exam_id': examId,
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
          'question_number': startNumber + i,
        }).select().single();

        final options = question['options'] as List? ?? [];
        for (final opt in options) {
          await _supabase.from('options').insert({
            'question_id': created['id'],
            'option_text': opt['option_text'],
            'is_correct': opt['is_correct'],
          });
        }
      }
    }
  }
}

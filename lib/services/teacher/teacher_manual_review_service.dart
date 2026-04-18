// ══════════════════════════════════════════════════════════════
// FILE   : teacher_manual_review_service.dart
// DOMAIN : Teacher — review manual jawaban siswa
// Methods: canReviewExam, getReviewData, submitReview
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TeacherManualReviewService {
  static final _supabase = Supabase.instance.client;

  // Cek apakah teacher login ditugaskan ke mapel+kelas ujian
  // Return: true jika boleh review
  static Future<bool> canReviewExam(String examId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;

      final result = await _supabase.rpc('check_teacher_can_review', params: {
        'p_exam_id': examId,
        'p_teacher_id': userId,
      });
      return result as bool? ?? false;
    } catch (e) {
      debugPrint('Error canReviewExam: $e');
      return false;
    }
  }

  // Ambil data review: soal, jawaban siswa, override yang ada
  // Return map dengan keys: result, questions, answers, overrides
  static Future<Map<String, dynamic>> getReviewData(String resultId) async {
    try {
      // Fetch result + student info + exam info
      final result = await _supabase
          .from('student_results')
          .select('''
            id,
            student_id,
            exam_id,
            score,
            percentage,
            grade,
            passed,
            is_manually_reviewed,
            reviewed_at,
            users!student_results_student_id_fkey(full_name, email),
            exams(id, title, subject_id, class_id,
              subjects(name), classes(name, grade_level))
          ''')
          .eq('id', resultId)
          .single();

      final examId = result['exam_id'] as String;
      final studentId = result['student_id'] as String;

      // Fetch soal ujian
      final questions = await _supabase
          .from('questions')
          .select('''
            id,
            question_number,
            question_text,
            question_type,
            options(id, option_text, is_correct)
          ''')
          .eq('exam_id', examId)
          .order('question_number');

      // Fetch jawaban siswa
      final answers = await _supabase
          .from('student_answers')
          .select('question_id, selected_option_id, answer_text')
          .eq('student_id', studentId)
          .eq('exam_id', examId);

      // Fetch override yang sudah ada (jika pernah direview)
      final overrides = await _supabase
          .from('exam_answer_overrides')
          .select('question_id, is_correct')
          .eq('result_id', resultId);

      return {
        'result': result,
        'questions': List<Map<String, dynamic>>.from(questions),
        'answers': List<Map<String, dynamic>>.from(answers),
        'overrides': List<Map<String, dynamic>>.from(overrides),
      };
    } catch (e) {
      debugPrint('Error getReviewData: $e');
      throw Exception('Gagal memuat data review: $e');
    }
  }

  // Submit review: upsert overrides lalu panggil RPC hitung ulang skor
  // overrides: Map<questionId, isCorrect>
  static Future<void> submitReview(
    String resultId,
    Map<String, bool> overrides,
  ) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User tidak terautentikasi');

      if (overrides.isNotEmpty) {
        final rows = overrides.entries
            .map((e) => {
                  'result_id': resultId,
                  'question_id': e.key,
                  'is_correct': e.value,
                  'overridden_by': userId,
                })
            .toList();

        await _supabase.from('exam_answer_overrides').upsert(
          rows,
          onConflict: 'result_id,question_id',
        );
      }

      // Hitung ulang skor via RPC
      await _supabase.rpc('recalculate_score_with_overrides', params: {
        'p_result_id': resultId,
      });
    } catch (e) {
      debugPrint('Error submitReview: $e');
      throw Exception('Gagal menyimpan review: $e');
    }
  }
}

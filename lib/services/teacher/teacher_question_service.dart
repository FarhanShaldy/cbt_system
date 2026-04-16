// ══════════════════════════════════════════════════════════════
// FILE   : teacher_question_service.dart
// DOMAIN : Teacher — question & options CRUD
// Methods: getQuestionsForExam, getQuestionCounts, saveQuestions,
//          updateQuestions
// ══════════════════════════════════════════════════════════════

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TeacherQuestionService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Fetch semua soal + options untuk 1 ujian
  // Dipakai oleh: exam_detail_notifier, exam_edit_notifier
  static Future<List<Map<String, dynamic>>> getQuestionsForExam(
      String examId) async {
    try {
      final response = await _supabase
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

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting questions for exam: $e');
      throw Exception('Gagal memuat soal ujian');
    }
  }

  // Batch count soal per exam
  // Return Map<examId, count>
  // Dipakai oleh: exams_notifier
  static Future<Map<String, int>> getQuestionCounts(
      List<String> examIds) async {
    final counts = <String, int>{};
    try {
      for (final examId in examIds) {
        final response = await _supabase
            .from('questions')
            .select('id')
            .eq('exam_id', examId);
        counts[examId] = response.length;
      }
    } catch (e) {
      debugPrint('Error getting question counts: $e');
      // Non-fatal: kembalikan counts yang sudah terkumpul
    }
    return counts;
  }

  // Insert soal + options baru (untuk exam creation)
  // Dipakai oleh: exam_creation_notifier
  static Future<void> saveQuestions(
    String examId,
    List<Map<String, dynamic>> mcQuestions,
    List<Map<String, dynamic>> essayQuestions,
  ) async {
    try {
      // Save Multiple Choice questions
      for (int i = 0; i < mcQuestions.length; i++) {
        final question = mcQuestions[i];

        final createdQuestion = await _supabase
            .from('questions')
            .insert({
              'exam_id': examId,
              'question_text': question['question_text'],
              'question_type': question['question_type'],
              'points': question['points'],
              'question_number': i + 1,
            })
            .select()
            .single();

        final options = question['options'] as List;
        for (final option in options) {
          await _supabase.from('options').insert({
            'question_id': createdQuestion['id'],
            'option_text': option['option_text'],
            'is_correct': option['is_correct'],
          });
        }
      }

      // Save Essay questions
      final mcCount = mcQuestions.length;
      for (int i = 0; i < essayQuestions.length; i++) {
        final question = essayQuestions[i];

        final createdQuestion = await _supabase
            .from('questions')
            .insert({
              'exam_id': examId,
              'question_text': question['question_text'],
              'question_type': question['question_type'],
              'points': question['points'],
              'question_number': mcCount + i + 1,
            })
            .select()
            .single();

        final keywords = question['keywords'] as List<dynamic>;
        await _supabase.from('options').insert({
          'question_id': createdQuestion['id'],
          'option_text': jsonEncode(keywords),
          'is_correct': true,
        });
      }
    } catch (e) {
      debugPrint('Error saving questions: $e');
      rethrow;
    }
  }

  // Complex CRUD soal untuk exam edit:
  // - Hapus soal yang dihapus user
  // - Update soal yang sudah ada
  // - Insert soal baru
  // Dipakai oleh: exam_edit_notifier
  static Future<void> updateQuestions(
    String examId,
    List<Map<String, dynamic>> mcQuestions,
    List<Map<String, dynamic>> essayQuestions,
  ) async {
    debugPrint('[TeacherQuestionService] updateQuestions() mulai');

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
    final toDelete = existingQuestions
        .map((q) => q['id'] as String)
        .where((id) => !currentIds.contains(id))
        .toList();

    // Step 4: Soft-remove (hapus options, set exam_id = null)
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

    // Step 6-9: Process questions — examId diteruskan agar INSERT soal baru bisa set exam_id
    final startNumber = existingMaxNumber + 1;
    await _processQuestionList(mcQuestions, examId, startNumber: startNumber);

    final essayStartNumber = startNumber + mcQuestions.length;
    await _processQuestionList(essayQuestions, examId,
        startNumber: essayStartNumber);

    debugPrint('[TeacherQuestionService] updateQuestions() selesai');
  }

  // examId wajib untuk INSERT soal baru (soal baru tidak punya field exam_id di map-nya)
  static Future<void> _processQuestionList(
    List<Map<String, dynamic>> questions,
    String examId, {
    int startNumber = 1,
  }) async {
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
        // INSERT new — gunakan examId dari parameter, bukan dari question map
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

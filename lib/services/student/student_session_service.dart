// ══════════════════════════════════════════════════════════════
// FILE   : student_session_service.dart
// DOMAIN : Student — sesi ujian (mulai, jawab, selesai, timer)
// Methods: startExam, submitAnswer, submitEssayAnswer,
//          getStudentAnswers, finishExam,
//          updateSessionOnPageEnter, updateSessionOnPageExit,
//          updateSessionOnExamCompleted, saveRemainingTime,
//          loadRemainingTime
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth_service.dart';

class StudentSessionService {
  static final _supabase = Supabase.instance.client;

  // ── Mulai & Selesai ──────────────────────────────────────────

  // Buat sesi baru atau kembalikan sesi yang sudah ada (resume)
  static Future<Map<String, dynamic>> startExam(String examId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final existing = await _supabase
        .from('student_exam_sessions')
        .select()
        .eq('student_id', userId)
        .eq('exam_id', examId)
        .maybeSingle();

    if (existing != null) return existing;

    final response = await _supabase
        .from('student_exam_sessions')
        .insert({
          'student_id': userId,
          'exam_id': examId,
          'start_time': DateTime.now().toIso8601String(),
          'end_time': null,
          'status': 'In Progress',
          'is_flagged': false,
        })
        .select()
        .single();

    return response;
  }

  // Tandai sesi selesai + jalankan RPC kalkulasi hasil
  static Future<void> finishExam(String examId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    await _supabase
        .from('student_exam_sessions')
        .update({
          'end_time': DateTime.now().toIso8601String(),
          'status': 'Completed',
        })
        .eq('student_id', userId)
        .eq('exam_id', examId);

    await _supabase.rpc('auto_store_exam_results', params: {
      'p_student_id': userId,
      'p_exam_id': examId,
    });
  }

  // ── Jawaban ──────────────────────────────────────────────────

  // Simpan/update jawaban pilihan ganda (upsert)
  static Future<void> submitAnswer({
    required String examId,
    required String questionId,
    required String optionId,
  }) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    debugPrint('StudentSessionService: submitAnswer - Q:$questionId O:$optionId');

    await _supabase.from('student_answers').upsert({
      'student_id': userId,
      'exam_id': examId,
      'question_id': questionId,
      'selected_option_id': optionId,
      'answer_time': DateTime.now().toIso8601String(),
    }, onConflict: 'student_id,exam_id,question_id');
  }

  // Simpan/update jawaban essay (upsert)
  static Future<void> submitEssayAnswer({
    required String examId,
    required String questionId,
    required String answerText,
  }) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    debugPrint('StudentSessionService: submitEssayAnswer - Q:$questionId');

    await _supabase.from('student_answers').upsert({
      'student_id': userId,
      'exam_id': examId,
      'question_id': questionId,
      'answer_text': answerText,
      'answer_time': DateTime.now().toIso8601String(),
    }, onConflict: 'student_id,exam_id,question_id');
  }

  // Fetch semua jawaban siswa untuk ujian (dipakai saat resume & review)
  static Future<List<Map<String, dynamic>>> getStudentAnswers(
      String examId) async {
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
        .eq('exam_id', examId);

    return List<Map<String, dynamic>>.from(response);
  }

  // ── Session Flags (lifecycle ujian) ─────────────────────────

  // Dipanggil saat student membuka halaman ujian — reset is_flagged
  // PENTING: hanya update jika status masih 'In Progress' — jangan overwrite
  // status Terminated/Completed yang sudah diset oleh guru
  static Future<void> updateSessionOnPageEnter(String examId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) return;

    debugPrint('StudentSessionService: updateSessionOnPageEnter exam=$examId');
    await _supabase.from('student_exam_sessions').update({
      'updated_at': DateTime.now().toIso8601String(),
      'is_flagged': false,
      'device_info': 'Flutter Mobile App',
    }).eq('student_id', userId).eq('exam_id', examId).eq('status', 'In Progress');
  }

  // Dipanggil saat student keluar halaman ujian — set is_flagged = true
  // PENTING: hanya update jika status masih 'In Progress' — jangan overwrite
  // status Terminated/Completed yang sudah diset oleh guru
  static Future<void> updateSessionOnPageExit(String examId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) return;

    debugPrint('StudentSessionService: updateSessionOnPageExit exam=$examId');
    await _supabase.from('student_exam_sessions').update({
      'updated_at': DateTime.now().toIso8601String(),
      'is_flagged': true,
      'flag_reason': 'Student navigated away from exam page',
      'device_info': 'Flutter Mobile App',
    }).eq('student_id', userId).eq('exam_id', examId).eq('status', 'In Progress');
  }

  // Dipanggil saat ujian selesai — update remaining_time + audit
  static Future<void> updateSessionOnExamCompleted(
    String examId, {
    required int remainingSeconds,
  }) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) return;

    // Tidak reset is_flagged — jika siswa melanggar selama ujian, flag harus tetap
    await _supabase.from('student_exam_sessions').update({
      'updated_at': DateTime.now().toIso8601String(),
      'remaining_time': remainingSeconds,
      'device_info': 'Flutter Mobile App',
    }).eq('student_id', userId).eq('exam_id', examId);
  }

  // ── Timer Persistence ────────────────────────────────────────

  // Simpan sisa waktu ke DB (dipanggil setiap 5 detik + saat app di-background)
  static Future<void> saveRemainingTime(
    String examId, {
    required int remainingSeconds,
  }) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) return;

    await _supabase.from('student_exam_sessions').update({
      'remaining_time': remainingSeconds,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('student_id', userId).eq('exam_id', examId);
  }

  // Load sisa waktu dari DB untuk resume setelah app di-background
  // Return: null jika tidak ada data atau userId kosong
  static Future<int?> loadRemainingTime(String examId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) return null;

    debugPrint('StudentSessionService: loadRemainingTime exam=$examId');
    final sessionData = await _supabase
        .from('student_exam_sessions')
        .select('remaining_time')
        .eq('student_id', userId)
        .eq('exam_id', examId)
        .single();

    return sessionData['remaining_time'] as int?;
  }

  // ── Guard Mode ───────────────────────────────────────────────

  // Catat pelanggaran siswa — set is_flagged=true, increment violation_count
  // Dipanggil oleh: exam_notifier.onViolationDetected()
  static Future<void> recordViolation(String examId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) return;

    debugPrint('StudentSessionService: recordViolation exam=$examId');

    // Fetch violation_count saat ini
    final session = await _supabase
        .from('student_exam_sessions')
        .select('violation_count')
        .eq('student_id', userId)
        .eq('exam_id', examId)
        .single();

    final currentCount = (session['violation_count'] as int?) ?? 0;

    await _supabase.from('student_exam_sessions').update({
      'is_flagged': true,
      'flag_reason': 'Student exited exam screen',
      'violation_count': currentCount + 1,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('student_id', userId).eq('exam_id', examId);
  }

  // Cek status sesi saat ini (untuk deteksi terminasi oleh guru)
  // Return: 'In Progress' | 'Completed' | 'Terminated' | null
  // Dipanggil oleh: exam_notifier._onTick() setiap 10 detik
  static Future<String?> checkSessionStatus(String examId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) return null;

    debugPrint('StudentSessionService: checkSessionStatus exam=$examId');
    final session = await _supabase
        .from('student_exam_sessions')
        .select('status')
        .eq('student_id', userId)
        .eq('exam_id', examId)
        .maybeSingle();

    return session?['status'] as String?;
  }

  // Hapus sesi yang baru dibuat jika siswa menolak Screen Pinning
  // Dipanggil oleh: exam_screen.dart saat Guard Mode Required → [Keluar]
  static Future<void> deleteSession(String examId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) return;

    debugPrint('StudentSessionService: deleteSession exam=$examId');
    await _supabase
        .from('student_exam_sessions')
        .delete()
        .eq('student_id', userId)
        .eq('exam_id', examId);
  }
}

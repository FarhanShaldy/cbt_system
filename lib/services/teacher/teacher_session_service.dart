// ══════════════════════════════════════════════════════════════
// FILE   : teacher_session_service.dart
// DOMAIN : Teacher — session monitoring & statistics
// Methods: getExamSessions, endStudentSession, getExamStatistics,
//          monitorActiveExam
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TeacherSessionService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Fetch semua sesi ujian + enrich user data
  // Dipakai oleh: exam_monitor_notifier, exam_detail_notifier
  static Future<List<Map<String, dynamic>>> getExamSessions(
      String examId) async {
    try {
      final sessionsResponse = await _supabase
          .from('student_exam_sessions')
          .select('''
            id,
            student_id,
            start_time,
            end_time,
            status,
            remaining_time,
            student_results(
              id,
              percentage,
              score,
              grade,
              passed,
              is_manually_reviewed
            )
          ''')
          .eq('exam_id', examId)
          .order('start_time', ascending: false);

      final sessions = List<Map<String, dynamic>>.from(sessionsResponse);

      // Enrich tiap sesi: user data + normalisasi student_results
      for (var session in sessions) {
        final studentId = session['student_id'];

        // Fetch user data — students table dulu, fallback users table, lalu truncated ID
        Map<String, dynamic>? userData;
        try {
          final studentResponse = await _supabase
              .from('students')
              .select('user_id, users(full_name, email)')
              .eq('user_id', studentId)
              .single();
          userData = studentResponse['users'];
        } catch (_) {
          try {
            userData = await _supabase
                .from('users')
                .select('full_name, email, role')
                .eq('id', studentId)
                .single();
          } catch (_) {
            final shortId = studentId.toString().substring(0, 8);
            userData = {'full_name': 'Siswa $shortId...', 'email': 'N/A'};
          }
        }
        session['users'] = userData;

        // Normalisasi student_results: list → Map? (Rule 2)
        final rawResults = session['student_results'];
        if (rawResults is List && rawResults.isNotEmpty) {
          session['student_results'] = rawResults.first as Map<String, dynamic>;
        } else if (rawResults is! Map<String, dynamic>?) {
          session['student_results'] = null;
        }
      }

      return sessions;
    } catch (e) {
      debugPrint('Error getting exam sessions: $e');
      throw Exception('Gagal memuat sesi ujian');
    }
  }

  // Mengakhiri sesi ujian siswa
  // Dipakai oleh: exam_monitor_notifier
  static Future<void> endStudentSession(String sessionId) async {
    try {
      await _supabase
          .from('student_exam_sessions')
          .update({
            'status': 'Completed',
            'end_time': DateTime.now().toIso8601String(),
          })
          .eq('id', sessionId);
    } catch (e) {
      debugPrint('Error ending student session: $e');
      throw Exception('Gagal mengakhiri sesi');
    }
  }

  // Terminasi paksa sesi siswa: hapus jawaban, status=Terminated, score=0
  // Dipanggil oleh: exam_monitor_notifier.terminateStudentSession()
  static Future<void> terminateStudentSession(String sessionId) async {
    try {
      // 1. Fetch student_id dan exam_id dari session
      final session = await _supabase
          .from('student_exam_sessions')
          .select('student_id, exam_id')
          .eq('id', sessionId)
          .single();

      final studentId = session['student_id'] as String;
      final examId = session['exam_id'] as String;

      // 2. Hapus semua jawaban siswa untuk ujian ini
      await _supabase
          .from('student_answers')
          .delete()
          .eq('student_id', studentId)
          .eq('exam_id', examId);

      // 3. Update status sesi menjadi Terminated
      await _supabase.from('student_exam_sessions').update({
        'status': 'Terminated',
        'end_time': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', sessionId);

      // 4. Upsert student_results dengan score 0
      await _supabase.from('student_results').upsert({
        'student_id': studentId,
        'exam_id': examId,
        'score': 0,
        'percentage': 0,
        'grade': '0',
        'passed': false,
      }, onConflict: 'student_id,exam_id');

      debugPrint('TeacherSessionService: terminateStudentSession selesai — $sessionId');
    } catch (e) {
      debugPrint('Error terminating student session: $e');
      throw Exception('Gagal menghentikan sesi siswa');
    }
  }

  // Statistik ujian: total/completed participants + avg score
  // Return fallback (tidak throw) — dipanggil dalam loop getDashboardStats
  static Future<Map<String, dynamic>> getExamStatistics(String examId) async {
    try {
      final totalParticipants = await _supabase
          .from('student_exam_sessions')
          .select()
          .eq('exam_id', examId);

      final completedParticipants = await _supabase
          .from('student_exam_sessions')
          .select()
          .eq('exam_id', examId)
          .not('end_time', 'is', null);

      final avgScoreResult = await _supabase
          .from('student_results')
          .select('percentage')
          .eq('exam_id', examId);

      double avgScore = 0;
      if (avgScoreResult.isNotEmpty) {
        final totalPercentage = avgScoreResult.fold<num>(
            0, (sum, result) => sum + (result['percentage'] as num));
        avgScore = totalPercentage / avgScoreResult.length;
        
        debugPrint('🧮 [ExamStats] Exam ${examId.substring(0, 8)} → ${avgScoreResult.length} results, total=${totalPercentage.toStringAsFixed(1)}, avg=${avgScore.toStringAsFixed(1)}');
        debugPrint('🧮 [ExamStats] Percentages: ${avgScoreResult.map((r) => r['percentage']).join(', ')}');
      } else {
        debugPrint('🧮 [ExamStats] Exam ${examId.substring(0, 8)} → 0 results, avg=0.0');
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

  // Stream realtime sesi aktif (untuk monitoring langsung)
  static Stream<List<Map<String, dynamic>>> monitorActiveExam(String examId) {
    return _supabase
        .from('student_exam_sessions')
        .stream(primaryKey: ['id'])
        .eq('exam_id', examId)
        .order('start_time', ascending: false);
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : teacher_assessment_service.dart
// DOMAIN : Teacher — penilaian per kelas+mapel
// Methods: getClassAssessment
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TeacherAssessmentService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch semua ujian pada [subjectId]+[classId] milik guru yang login,
  /// beserta rata-rata nilai dan jumlah peserta per ujian.
  ///
  /// Return: {
  ///   exams: [ {id, title, status, start_time, end_time, exam_types,
  ///             average_score: double?, participant_count: int} ],
  ///   overall_average: double?,   // rata-rata semua nilai di kelas ini
  ///   total_exams:     int,
  ///   total_students:  int,       // unik peserta yang sudah selesai
  /// }
  static Future<Map<String, dynamic>> getClassAssessment({
    required String subjectId,
    required String classId,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // ── 1. Ambil ujian milik guru untuk mapel+kelas ini ──────────────
      final examsRaw = await _supabase
          .from('exams')
          .select('id, title, status, start_time, end_time, exam_types(name)')
          .eq('subject_id', subjectId)
          .eq('class_id', classId)
          .eq('created_by', userId)
          .order('start_time', ascending: false);

      final exams = List<Map<String, dynamic>>.from(examsRaw as List);
      if (exams.isEmpty) {
        return {
          'exams': <Map<String, dynamic>>[],
          'overall_average': null,
          'total_exams': 0,
          'total_students': 0,
        };
      }

      final examIds = exams.map((e) => e['id'] as String).toList();

      // ── 2. Batch fetch nilai dari student_results ─────────────────────
      final scoresRaw = await _supabase
          .from('student_results')
          .select('exam_id, score')
          .inFilter('exam_id', examIds);

      // Kelompokkan score per exam_id
      final examScores = <String, List<num>>{};
      for (final row in (scoresRaw as List)) {
        final eid = row['exam_id'] as String? ?? '';
        final score = (row['score'] as num?) ?? 0;
        if (eid.isEmpty) continue;
        examScores.putIfAbsent(eid, () => []).add(score);
      }

      // ── 3. Enrich exam dengan average_score + participant_count ───────
      final enrichedExams = exams.map((exam) {
        final eid = exam['id'] as String;
        final scores = examScores[eid] ?? [];
        final avg = scores.isEmpty
            ? null
            : scores.fold<num>(0, (s, v) => s + v) / scores.length;
        return Map<String, dynamic>.from(exam)
          ..['average_score'] = avg
          ..['participant_count'] = scores.length;
      }).toList();

      // ── 4. Overall average (semua nilai di kelas ini) ─────────────────
      final allScores =
          examScores.values.expand((s) => s).toList();
      final overallAvg = allScores.isEmpty
          ? null
          : allScores.fold<num>(0, (s, v) => s + v) / allScores.length;

      // ── 5. Jumlah siswa unik yang sudah selesai ───────────────────────
      final sessionsRaw = await _supabase
          .from('student_exam_sessions')
          .select('student_id')
          .inFilter('exam_id', examIds)
          .eq('status', 'Completed');

      final uniqueStudents = <String>{};
      for (final row in (sessionsRaw as List)) {
        final sid = row['student_id'] as String? ?? '';
        if (sid.isNotEmpty) uniqueStudents.add(sid);
      }

      return {
        'exams': enrichedExams,
        'overall_average': overallAvg,
        'total_exams': exams.length,
        'total_students': uniqueStudents.length,
      };
    } catch (e) {
      debugPrint('Error getClassAssessment: $e');
      throw Exception('Gagal memuat data penilaian kelas');
    }
  }
}

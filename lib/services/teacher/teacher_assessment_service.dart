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
    debugPrint('[Service] subjectId: $subjectId');
  debugPrint('[Service] classId: $classId');
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // ── 1. Ambil ujian milik guru untuk mapel+kelas ini ──────────────
      debugPrint('[Service] STEP 1 - mulai query exams');
      final examsRaw = await _supabase
          .from('exams')
          .select('id, title, status, start_time, end_time, exam_types(name)')
          .eq('subject_id', subjectId)
          .eq('class_id', classId)
          .eq('created_by', userId)
          .order('start_time', ascending: false);

      final exams = List<Map<String, dynamic>>.from(examsRaw as List);

      // ── 6. Alternatif hitung total siswa berdasarkan kelasnya ───────────────
      debugPrint('[Service] STEP 6 - mulai query students');
       final studentsRaw = await _supabase
          .from('students')
          .select('user_id')
          .eq('class_id', classId);

        debugPrint('[Service] studentsRaw length: ${studentsRaw.length}');
        debugPrint('[Service] studentsRaw isi: ${studentsRaw.toString()}');
          debugPrint('[Service] STEP 6 selesai - ${studentsRaw.length} students');
          

      final uniqueStudents = <String>{};
      for (final row in (studentsRaw as List)) {
        final sid = row['user_id'] as String? ?? '';
        if (sid.isNotEmpty) uniqueStudents.add(sid);
      }

      final sumpassedstudent = await _supabase
          .from('student_results')
          .select('passed')
          .inFilter('exam_id', exams.map((e) => e['id'] as String).toList())
          .eq('passed', true);
          debugPrint('[Service] jumlah passed student: ${sumpassedstudent.length}');
      
      final sumsubjects = await _supabase
          .from('teacher_courses')
          .select('class_id')
          .eq('teacher_id', userId);

      final sumclasses = await _supabase
      .from('teacher_courses')
      .select('class_id')
      .eq("teacher_id", userId);
      
      
      if (exams.isEmpty) {
        return {
          'exams': <Map<String, dynamic>>[],
          'overall_average': null,
          'total_exams': 0,
          'total_students': uniqueStudents.length,
          'passed_student_count': sumpassedstudent.length,
          'sumsubjects' : sumsubjects.length,
          'sumclass' : sumclasses.length,
        };
      }

      debugPrint('[Service] jumlah exams ditemukan: ${exams.length}');
      debugPrint('[Service] STEP 1 selesai - ${examsRaw.length} exams');


      final examIds = exams.map((e) => e['id'] as String).toList();

      // ── 2. Batch fetch persentase nilai dari student_results ──────────
      debugPrint('[Service] STEP 2 - mulai enrichedExams');
      final scoresRaw = await _supabase
          .from('student_results')
          .select('exam_id, percentage')
          .inFilter('exam_id', examIds);

      // Kelompokkan percentage per exam_id
      final examScores = <String, List<num>>{};
      for (final row in (scoresRaw as List)) {
        final eid = row['exam_id'] as String? ?? '';
        final percentage = (row['percentage'] as num?) ?? 0;
        if (eid.isEmpty) continue;
        examScores.putIfAbsent(eid, () => []).add(percentage);
      }
       debugPrint('[Service] STEP 2 selesai');

      // ── 3. Enrich exam: avg score / total students ────────────────────
      final enrichedExams = exams.map((exam) {
        final eid = exam['id'] as String;
        final scores = examScores[eid] ?? [];
        final scoreSum = scores.fold<num>(0, (s, v) => s + v);
        final avg = uniqueStudents.isEmpty 
            ? 0.0 
            : scoreSum / uniqueStudents.length;
        return Map<String, dynamic>.from(exam)
          ..['average_score'] = avg
          ..['participant_count'] = scores.length;
      }).toList();
        debugPrint('[Service] enrichedExams: ${enrichedExams.toString()}');

      // ── 4. Overall average = sum of exam averages / total students ─────
      final sumExamAverages = enrichedExams.fold<num>(
        0, (s, exam) => s + (exam['average_score'] as num)
      );
      final overallAvg = exams.isEmpty 
          ? null 
          : sumExamAverages / exams.length;
        debugPrint('[Service] overallAvg: ${overallAvg?.toStringAsFixed(2)}');

      //menghitung jumlah subject guru
      // ── 7. Hitung Persentase Kelulusan
      

      // ── 5. Jumlah siswa unik yang sudah selesai ───────────────────────
      // final sessionsRaw = await _supabase
      //     .from('student_exam_sessions')
      //     .select('student_id')
      //     .inFilter('exam_id', examIds)
      //     .eq('status', 'Completed');
      return {
        'exams': enrichedExams,
        'overall_average': overallAvg,
        'total_exams': exams.length,
        'total_students': uniqueStudents.length,
        'passed_student_count': sumpassedstudent.length,
        'sumsubjects' : sumsubjects.length,
        'sumclass' : sumclasses.length,

      };
    } catch (e) {
      debugPrint('Error getClassAssessment: $e');
      throw Exception('Gagal memuat data penilaian kelas');
    }
  }
}

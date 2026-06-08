// ══════════════════════════════════════════════════════════════
// FILE   : teacher_dashboard_service.dart
// DOMAIN : Teacher — dashboard stats & activities
// Methods: getDashboardStats, getSystemActivities, getRecentActivities
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth_service.dart';
import 'teacher_assessment_service.dart';

class TeacherDashboardService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Statistik lengkap untuk dashboard teacher
  static Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final teacherId = AuthService.currentUser?.id;
      if (teacherId == null) throw Exception('User not authenticated');

      final now = DateTime.now().toIso8601String();

      final totalExams = await _supabase
          .from('exams')
          .select('id, class_id, start_time, end_time')
          .eq('created_by', teacherId);

      final activeExams = await _supabase
          .from('exams')
          .select('id, title, start_time, end_time')
          .eq('created_by', teacherId)
          .lte('start_time', now)
          .gte('end_time', now);

      final upcomingExams = await _supabase
          .from('exams')
          .select('id, title, start_time')
          .eq('created_by', teacherId)
          .gt('start_time', now)
          .order('start_time', ascending: true)
          .limit(5);

      final recentCompletedExams = await _supabase
          .from('exams')
          .select('id, title, end_time')
          .eq('created_by', teacherId)
          .lt('end_time', now)
          .order('end_time', ascending: false)
          .limit(5);

      final activeSessions = await _supabase
          .from('student_exam_sessions')
          .select('exam_id, student_id, start_time')
          .eq('status', 'In Progress');

      // Ambil semua subject_id dari teacher_courses untuk guru ini
      final teacherCourses = await _supabase
          .from('teacher_courses')
          .select('subject_id')
          .eq('teacher_id', teacherId);

      final subjectIds = teacherCourses.map((c) => c['subject_id'] as String).toList();

      // Jika tidak ada subject_id, gunakan dummy ID
      final firstSubjectId = subjectIds.isNotEmpty ? subjectIds[0] : 'dummy-subject-id-123';

      final teacherClasses = await _supabase
          .from('teacher_courses')
          .select('class_id')
          .eq('teacher_id', teacherId);

      final classIds = 
          teacherClasses.map((c) => c['class_id'] as String).toList();
          
      final examIds = 
          totalExams.map((e) => e['id'] as String).toList();

      int totalStudents = 0;
      if (classIds.isNotEmpty) {
        final allStudents =
            await _supabase.from('students').select('id, class_id');
        totalStudents = allStudents
            .where((s) => classIds.contains(s['class_id']))
            .length;
      }

      int passedstudentcounts = 0;
      int totalParticipants = 0;
      int totalCompleted = 0; // Tetap dipertahankan jika komponen UI lain membutuhkannya
      double overallAverage = 0.0;
      double sumOfClassAverages = 0.0;
      double sumofOveralAvarages = 0.0;
      int qualifiedClassCount = 0;
      
      // 🌟 VARIABEL BARU: Menampung total slot evaluasi (Jumlah Siswa Unik x Jumlah Mapel)
      int totalEvaluationSlots = 0; 
      List<Map<String, dynamic>> examStatsList = [];

      // Ambal relasi kombinasi pasangan subject_id dan class_id murni dari teacher_courses
      final coursesRaw = await _supabase
          .from('teacher_courses')
          .select('subject_id, class_id')
          .eq('teacher_id', teacherId);

      // Loop berdasarkan relasi mengajar yang valid agar subject_id tidak ter-hardcode lagi
      for (final course in (coursesRaw as List)) {
        final sId = course['subject_id'] as String? ?? '';
        final cId = course['class_id'] as String? ?? '';
        if (sId.isEmpty || cId.isEmpty) continue;

        final classAssessment = await TeacherAssessmentService.getClassAssessment(
          subjectId: sId,
          classId: cId,
        );
        
        final classOverallAvg = classAssessment['overall_average'] as double?;
        final numExamsInClass = classAssessment['total_exams'] as int? ?? 0;
        
        // 🌟 AMBIL JUMLAH FISIK SISWA UNIK DI KELAS INI
        final studentsInClass = classAssessment['total_students'] as int? ?? 0; 

        // Akumulasi total siswa lulus dari semua kelas/ujian yang diajar
        passedstudentcounts += classAssessment['passed_student_count'] as int? ?? 0;
        
        // Tetap hitung totalCompleted jika variabel ini dipakai untuk statistik counter teks biasa
        totalCompleted += numExamsInClass; 

        // 🌟 AKUMULASIKAN TOTAL SLOT EVALUASI (3 siswa di kelas MTK + 3 siswa di kelas Fisika = 6 slot)
        totalEvaluationSlots += studentsInClass;

        if (classOverallAvg != null && numExamsInClass > 0) {
          sumOfClassAverages += classOverallAvg;
          qualifiedClassCount++;
        }
      }

      // Hitung rata-rata keseluruhan dari seluruh kelas & mata pelajaran yang aktif
      overallAverage = qualifiedClassCount > 0
          ? sumOfClassAverages / qualifiedClassCount
          : 0.0;

      debugPrint('🏁 [Dashboard] Final: sum=${sumOfClassAverages.toStringAsFixed(1)}, count=$qualifiedClassCount, avg=${overallAverage.toStringAsFixed(1)}');

      return {
        'total_exams': totalExams.length,
        'active_exams': activeExams.length,
        'upcoming_exams': upcomingExams,
        'recent_completed_exams': recentCompletedExams,
        'total_students': totalStudents,
        'active_sessions': activeSessions.length,
        'total_participants': totalParticipants,
        'total_completed': totalCompleted,
        'overall_average_score': overallAverage.toStringAsFixed(1),
        
        // 🌟 UBAH BAGIAN INI AGAR MEMBAGI DENGAN TOTAL SLOT EVALUASI SISWA UNIK
        'completion_rate': totalEvaluationSlots > 0
            ? ((passedstudentcounts / totalEvaluationSlots) * 100).toStringAsFixed(1)
            : '0.0',
        'exam_stats_list': examStatsList,
      };

    } catch (e) {
      debugPrint('Error getting teacher dashboard stats: $e');
      return {
        'total_exams': 0,
        'active_exams': 0,
        'upcoming_exams': [],
        'recent_completed_exams': [],
        'total_students': 0,
        'active_sessions': 0,
        'total_participants': 0,
        'total_completed': 0,
        'overall_average_score': '0.0',
        'completion_rate': '0.0',
        'exam_stats_list': [],
      };
    }
  }

  // Aktivitas sistem terbaru (sessions + results) untuk dashboard
  static Future<List<Map<String, dynamic>>> getSystemActivities(
      {int limit = 10}) async {
    try {
      List<Map<String, dynamic>> allActivities = [];

      try {
        final sessions = await _supabase
            .from('student_exam_sessions')
            .select('''
              id,
              exam_id,
              created_at,
              users!inner(full_name),
              exams!inner(title, created_by)
            ''')
            .order('created_at', ascending: false)
            .limit(limit ~/ 2);

        for (final session in sessions) {
          allActivities.add({
            'id': session['id'],
            'type': 'exam_started',
            'title': 'Ujian Dimulai',
            'subtitle':
                '${session['users']['full_name']} memulai ${session['exams']['title']}',
            'user': session['users']['full_name'],
            'icon': 'play_circle',
            'color': 'blue',
            'created_at': session['created_at'],
          });
        }
      } catch (e) {
        debugPrint('Error fetching sessions: $e');
      }

      try {
        final results = await _supabase
            .from('student_results')
            .select('''
              id,
              percentage,
              created_at,
              users!inner(full_name),
              exams!inner(title, created_by)
            ''')
            .order('created_at', ascending: false)
            .limit(limit ~/ 2);

        for (final result in results) {
          allActivities.add({
            'id': result['id'],
            'type': 'exam_completed',
            'title': 'Ujian Selesai',
            'subtitle':
                '${result['users']['full_name']} menyelesaikan ${result['exams']['title']} (Score: ${result['percentage']})',
            'user': result['users']['full_name'],
            'icon': 'check_circle',
            'color': 'green',
            'created_at': result['created_at'],
          });
        }
      } catch (e) {
        debugPrint('Error fetching results: $e');
      }

      allActivities.sort((a, b) {
        final dateA = DateTime.parse(a['created_at']);
        final dateB = DateTime.parse(b['created_at']);
        return dateB.compareTo(dateA);
      });

      allActivities = allActivities.take(limit).toList();

      return allActivities.map((activity) {
        return {
          ...activity,
          'timeAgo': _formatTimeAgo(activity['created_at']),
        };
      }).toList();
    } catch (e) {
      debugPrint('Error in getSystemActivities: $e');
      return [
        {
          'id': 'error',
          'type': 'error',
          'title': 'Tidak dapat memuat aktivitas',
          'subtitle': 'Terjadi kesalahan saat mengambil data',
          'user': 'System',
          'icon': 'error',
          'color': 'red',
          'timeAgo': 'Baru saja',
        }
      ];
    }
  }

  // Aktivitas dengan warna untuk recent activities section
  static Future<List<Map<String, dynamic>>> getRecentActivities() async {
    try {
      final teacherId = AuthService.currentUser?.id;
      if (teacherId == null) return [];

      final teacherExams = await _supabase
          .from('exams')
          .select('id')
          .eq('created_by', teacherId);

      final teacherExamIds = teacherExams.map((e) => e['id']).toList();

      final recentSessions = await _supabase
          .from('student_exam_sessions')
          .select('''
            *,
            exams(title, subjects(name)),
            users(full_name)
          ''')
          .order('start_time', ascending: false)
          .limit(10);

      final filteredSessions = recentSessions
          .where((session) => teacherExamIds.contains(session['exam_id']))
          .toList();

      List<Map<String, dynamic>> activities = [];

      for (final session in filteredSessions) {
        String activityType;
        String description;
        String iconName;
        String color;

        if (session['status'] == 'In Progress') {
          activityType = 'exam_in_progress';
          description =
              '${session['users']['full_name']} sedang mengerjakan ${session['exams']['title']}';
          iconName = 'play_circle';
          color = 'green';
        } else if (session['status'] == 'Completed') {
          activityType = 'exam_completed';
          description =
              '${session['users']['full_name']} menyelesaikan ${session['exams']['title']}';
          iconName = 'check_circle';
          color = 'blue';
        } else {
          activityType = 'exam_started';
          description =
              '${session['users']['full_name']} memulai ${session['exams']['title']}';
          iconName = 'play_arrow';
          color = 'yellow';
        }

        activities.add({
          'type': activityType,
          'description': description,
          'icon_name': iconName,
          'color': color,
          'time_ago': _formatTimeAgo(session['start_time']),
          'exam_title': session['exams']['title'],
          'subject_name': session['exams']['subjects']['name'],
          'student_name': session['users']['full_name'],
        });
      }

      return activities;
    } catch (e) {
      debugPrint('Error getting recent activities: $e');
      return [];
    }
  }

  static String _formatTimeAgo(String dateTimeString) {
    try {
      if (dateTimeString.isEmpty ||
          dateTimeString.toLowerCase() == 'null') {
        return 'Waktu tidak tersedia';
      }
      final dateTime = DateTime.parse(dateTimeString);
      final now = DateTime.now().toUtc();
      final difference = now.difference(dateTime);

      if (difference.inMinutes < 1) {
        return 'Baru saja';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes} menit yang lalu';
      } else if (difference.inHours < 24) {
        return '${difference.inHours} jam yang lalu';
      } else {
        return '${difference.inDays} hari yang lalu';
      }
    } catch (e) {
      return 'Waktu tidak valid';
    }
  }
}

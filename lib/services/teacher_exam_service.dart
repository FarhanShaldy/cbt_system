// ══════════════════════════════════════════════════════════════
// FILE   : teacher_exam_service.dart
// DOMAIN : Teacher — membuat & memantau ujian
// Methods: getAllExams, createExam, monitorActiveExam,
//          getExamStatistics, getTeacherDashboardStats,
//          getTeacherRecentActivities, getTeacherSystemActivities
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';
import 'edge_function_service.dart';
import '../theme/app_theme.dart';

class TeacherExamService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Get all exams for teacher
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

      debugPrint('📤 Exam created successfully, notifying students...');
      EdgeFunctionService.notifyExamCreated(response);

      return response;
    } catch (e) {
      debugPrint('Error creating exam: $e');
      throw Exception('Gagal membuat ujian baru');
    }
  }

  // Monitor active exam sessions (realtime stream)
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

  // Get comprehensive dashboard statistics for teachers
  static Future<Map<String, dynamic>> getTeacherDashboardStats() async {
    try {
      final teacherId = AuthService.currentUser?.id;
      if (teacherId == null) throw Exception('User not authenticated');

      final now = DateTime.now().toIso8601String();

      final totalExams = await _supabase
          .from('exams')
          .select('id, start_time, end_time')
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

      final teacherClasses = await _supabase
          .from('teacher_courses')
          .select('class_id')
          .eq('teacher_id', teacherId);

      final classIds = teacherClasses.map((c) => c['class_id'] as String).toList();

      int totalStudents = 0;
      if (classIds.isNotEmpty) {
        final allStudents = await _supabase
            .from('students')
            .select('id, class_id');
        totalStudents = allStudents
            .where((s) => classIds.contains(s['class_id']))
            .length;
      }

      int totalParticipants = 0;
      int totalCompleted = 0;
      double overallAverage = 0.0;
      List<Map<String, dynamic>> examStatsList = [];

      for (final exam in totalExams) {
        final stats = await getExamStatistics(exam['id']);
        totalParticipants += stats['total_participants'] as int;
        totalCompleted += stats['completed_participants'] as int;
        overallAverage += double.tryParse(stats['average_score'].toString()) ?? 0.0;

        examStatsList.add({
          'exam_id': exam['id'],
          'total_participants': stats['total_participants'],
          'completed_participants': stats['completed_participants'],
          'average_score': stats['average_score'],
        });
      }

      overallAverage = totalExams.isNotEmpty ? overallAverage / totalExams.length : 0.0;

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
        'completion_rate': totalParticipants > 0
            ? ((totalCompleted / totalParticipants) * 100).toStringAsFixed(1)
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

  // Get recent activities for teacher dashboard
  static Future<List<Map<String, dynamic>>> getTeacherRecentActivities() async {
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
        Color color;

        if (session['status'] == 'In Progress') {
          activityType = 'exam_in_progress';
          description = '${session['users']['full_name']} sedang mengerjakan ${session['exams']['title']}';
          iconName = 'play_circle';
          color = AppTheme.materialGreen;
        } else if (session['status'] == 'Completed') {
          activityType = 'exam_completed';
          description = '${session['users']['full_name']} menyelesaikan ${session['exams']['title']}';
          iconName = 'check_circle';
          color = AppTheme.primaryBlue;
        } else {
          activityType = 'exam_started';
          description = '${session['users']['full_name']} memulai ${session['exams']['title']}';
          iconName = 'play_arrow';
          color = AppTheme.accentYellowOrange;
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
      debugPrint('Error getting teacher recent activities: $e');
      return [];
    }
  }

  // Get teacher-specific system activities
  static Future<List<Map<String, dynamic>>> getTeacherSystemActivities({int limit = 10}) async {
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
            'subtitle': '${session['users']['full_name']} memulai ${session['exams']['title']}',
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
            'subtitle': '${result['users']['full_name']} menyelesaikan ${result['exams']['title']} (Score: ${result['percentage']})',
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
      debugPrint('Error in getTeacherSystemActivities: $e');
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

  static String _formatTimeAgo(String dateTimeString) {
    try {
      if (dateTimeString.isEmpty || dateTimeString.toLowerCase() == 'null') {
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

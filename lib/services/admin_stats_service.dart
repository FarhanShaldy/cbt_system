// ══════════════════════════════════════════════════════════════
// FILE   : admin_stats_service.dart
// DOMAIN : Statistics & Activities
// Methods: getSystemStatistics, getExamStatistics,
//          getAdminSystemStats, getRecentActivities,
//          getSystemActivities
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminStatsService {
  static final SupabaseClient _supabase = Supabase.instance.client;
  static SupabaseClient get _adminClient => SupabaseClient(
    dotenv.env['SUPABASE_URL']!,
    dotenv.env['SUPABASE_SERVICE_ROLE_KEY']!,
  );

  // Get system statistics
  static Future<Map<String, int>> getSystemStatistics() async {
    try {
      // Use RPC function to bypass RLS for admin statistics
      final stats = await _supabase.rpc('get_admin_statistics');

      return {
        'totalStudents': stats['total_students'] ?? 0,
        'totalTeachers': stats['total_teachers'] ?? 0,
        'totalClasses': stats['total_classes'] ?? 0,
        'totalExams': stats['total_exams'] ?? 0,
      };
    } catch (e) {
      // Fallback to direct queries if RPC fails
      try {
        final studentsResponse = await _supabase
            .from('students')
            .select('id')
            .count();

        final classesResponse = await _supabase
            .from('classes')
            .select('id')
            .count();

        final examsResponse = await _supabase
            .from('exams')
            .select('id')
            .count();

        final teachersCount = await _getTeachersCount();

        return {
          'totalStudents': studentsResponse.count,
          'totalTeachers': teachersCount,
          'totalClasses': classesResponse.count,
          'totalExams': examsResponse.count,
        };
      } catch (fallbackError) {
        return {
          'totalStudents': 0,
          'totalTeachers': 0,
          'totalClasses': 0,
          'totalExams': 0,
        };
      }
    }
  }

  static Future<int> _getTeachersCount() async {
    try {
      final result = await _supabase.rpc('count_users_by_role', params: {'role': 'Teacher'});
      return result ?? 0;
    } catch (e) {
      try {
        final response = await _supabase
            .from('users')
            .select('id')
            .eq('role', 'Teacher');
        return response.length;
      } catch (directError) {
        return 0;
      }
    }
  }

  // Get exam statistics
  static Future<Map<String, dynamic>> getExamStatistics() async {
    try {
      final activeExamsResponse = await _supabase
          .from('exams')
          .select('id')
          .eq('status', 'Active')
          .gte('start_time', DateTime.now().toIso8601String())
          .lte('end_time', DateTime.now().toIso8601String())
          .count();

      final totalSessionsResponse = await _supabase
          .from('student_exam_sessions')
          .select('id')
          .count();

      final completedSessionsResponse = await _supabase
          .from('student_exam_sessions')
          .select('id')
          .eq('status', 'Completed')
          .count();

      return {
        'activeExams': activeExamsResponse.count,
        'totalSessions': totalSessionsResponse.count,
        'completedSessions': completedSessionsResponse.count,
      };
    } catch (e) {
      return {
        'activeExams': 0,
        'totalSessions': 0,
        'completedSessions': 0,
      };
    }
  }

  // Get system statistics using admin client
  static Future<Map<String, dynamic>> getAdminSystemStats() async {
    try {
      debugPrint('Admin: Fetching system statistics');

      final usersCount = await _adminClient.from('users').select('id');
      final examsCount = await _adminClient.from('exams').select('id');
      final sessionsCount = await _adminClient.from('student_exam_sessions').select('id');

      final stats = {
        'total_users': usersCount.length,
        'total_exams': examsCount.length,
        'total_sessions': sessionsCount.length,
        'updated_at': DateTime.now().toIso8601String(),
      };

      debugPrint('Admin: System stats retrieved - $stats');
      return stats;
    } catch (e) {
      debugPrint('Admin: Error fetching system stats - $e');
      return {};
    }
  }

  // Get recent activities from audit log
  static Future<List<Map<String, dynamic>>> getRecentActivities({int limit = 5}) async {
    try {
      final activities = await _supabase
          .from('audit_log')
          .select('''
            action,
            table_name,
            created_at,
            user_id,
            users!inner(full_name)
          ''')
          .order('created_at', ascending: false)
          .limit(limit);

      return activities.map((activity) {
        return {
          'title': activity['action'],
          'subtitle': _formatTimeAgo(activity['created_at']),
          'user': activity['users']['full_name'] ?? 'System',
          'table': activity['table_name'],
        };
      }).toList();
    } catch (e) {
      return [
        {
          'title': 'Tidak dapat memuat aktivitas terkini',
          'subtitle': 'Coba lagi nanti',
          'user': 'System',
          'table': 'System',
        }
      ];
    }
  }

  // Get comprehensive system activities
  static Future<List<Map<String, dynamic>>> getSystemActivities({int limit = 10}) async {
    try {
      List<Map<String, dynamic>> allActivities = [];

      // 1. Recent exams created by teachers
      try {
        final exams = await _adminClient
            .from('exams')
            .select('''
              id,
              title,
              created_at,
              updated_at,
              users!inner(full_name, role)
            ''')
            .eq('users.role', 'Teacher')
            .order('updated_at', ascending: false)
            .limit(limit ~/ 3);

        for (final exam in exams) {
          allActivities.add({
            'id': exam['id'],
            'type': 'exam_created',
            'title': 'Ujian Baru Dibuat',
            'subtitle': '${exam['title']} oleh ${exam['users']['full_name']}',
            'user': exam['users']['full_name'],
            'icon': 'quiz',
            'color': 'blue',
            'created_at': exam['updated_at'] ?? exam['created_at'],
          });
        }
      } catch (e) {
        debugPrint('Error fetching exams: $e');
      }

      // 2. Recent exam sessions
      try {
        final sessions = await _supabase
            .from('student_exam_sessions')
            .select('''
              id,
              exam_id,
              created_at,
              users!inner(full_name),
              exams!inner(title)
            ''')
            .order('created_at', ascending: false)
            .limit(limit ~/ 3);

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

      // 3. Recent exam results
      try {
        final results = await _supabase
            .from('student_results')
            .select('''
              id,
              percentage,
              created_at,
              users!inner(full_name),
              exams!inner(title)
            ''')
            .order('created_at', ascending: false)
            .limit(limit ~/ 3);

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

      // 4. Recent user registrations
      try {
        final users = await _supabase
            .from('users')
            .select('full_name, role, created_at')
            .order('created_at', ascending: false)
            .limit(limit ~/ 4);

        for (final user in users) {
          final roleText = user['role'] == 'Student' ? 'Siswa' :
                           user['role'] == 'Teacher' ? 'Guru' : 'Admin';
          allActivities.add({
            'id': user['full_name'],
            'type': 'user_registered',
            'title': 'Pengguna Baru',
            'subtitle': '${user['full_name']} ($roleText) bergabung',
            'user': user['full_name'],
            'icon': 'person_add',
            'color': 'purple',
            'created_at': user['created_at'],
          });
        }
      } catch (e) {
        debugPrint('Error fetching users: $e');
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

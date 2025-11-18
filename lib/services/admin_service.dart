import 'package:supabase_flutter/supabase_flutter.dart';

class AdminService {
  static final SupabaseClient _supabase = Supabase.instance.client;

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

        // For teachers, try a different approach
        final teachersCount = await _getTeachersCount();

        return {
          'totalStudents': studentsResponse.count,
          'totalTeachers': teachersCount,
          'totalClasses': classesResponse.count,
          'totalExams': examsResponse.count,
        };
      } catch (fallbackError) {
        // Return default values on error
        return {
          'totalStudents': 0,
          'totalTeachers': 0,
          'totalClasses': 0,
          'totalExams': 0,
        };
      }
    }
  }

  // Helper method to get teachers count with proper RLS handling
  static Future<int> _getTeachersCount() async {
    try {
      // Try using raw SQL query to bypass RLS for admin
      final result = await _supabase.rpc('count_users_by_role', params: {'role': 'Teacher'});
      return result ?? 0;
    } catch (e) {
      // Fallback: try to get users without RLS restrictions
      // This won't work if RLS is too strict, but it's worth a try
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
        final createdAt = DateTime.parse(activity['created_at']);
        final now = DateTime.now();
        final difference = now.difference(createdAt);

        String timeAgo;
        if (difference.inMinutes < 1) {
          timeAgo = 'Baru saja';
        } else if (difference.inMinutes < 60) {
          timeAgo = '${difference.inMinutes} menit yang lalu';
        } else if (difference.inHours < 24) {
          timeAgo = '${difference.inHours} jam yang lalu';
        } else {
          timeAgo = '${difference.inDays} hari yang lalu';
        }

        return {
          'title': activity['action'],
          'subtitle': timeAgo,
          'user': activity['users']['full_name'] ?? 'System',
          'table': activity['table_name'],
        };
      }).toList();
    } catch (e) {
      // Return default activities on error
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
}
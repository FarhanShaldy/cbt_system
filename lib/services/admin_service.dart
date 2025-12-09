import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminService {
  // Regular client untuk read operations (dengan RLS)
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Admin client dengan service role key untuk admin operations
  static final SupabaseClient _adminClient = SupabaseClient(
    'https://ajwibhjevezggszfmbyj.supabase.co', // Your Project URL
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFqd2liaGpldmV6Z2dzemZtYnlqIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc2MTczODE0MCwiZXhwIjoyMDc3MzE0MTQwfQ.PdLbmuJE0U7mzvn9PXPs4Gk-8WQ_XF5_rY3PLbBVgp0' // Service Role Key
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
        return {
          'title': activity['action'],
          'subtitle': _formatTimeAgo(activity['created_at']),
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

  // Helper function to format time ago (reusable)
  static String _formatTimeAgo(String dateTimeString) {
    try {
      // Handle potential null or empty values
      if (dateTimeString == null || dateTimeString.isEmpty || dateTimeString.toLowerCase() == 'null') {
        return 'Waktu tidak tersedia';
      }

      // Parse datetime - use UTC for consistency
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

  
  // Get comprehensive system activities
  static Future<List<Map<String, dynamic>>> getSystemActivities({int limit = 10}) async {
    try {
      List<Map<String, dynamic>> allActivities = [];

      // 1. Get recent exams created by teachers - Use admin client to bypass RLS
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
        print('Error fetching exams: $e');
      }

      // 2. Get recent exam sessions (students starting exams)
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
        print('Error fetching sessions: $e');
      }

      // 3. Get recent exam results (students completing exams)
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
        print('Error fetching results: $e');
      }

      // 4. Get recent user registrations
      try {
        final users = await _supabase
            .from('users')
            .select('''
              full_name,
              role,
              created_at
            ''')
            .order('created_at', ascending: false)
            .limit(limit ~/ 4);

        for (final user in users) {
          String roleText = user['role'] == 'Student' ? 'Siswa' :
                           user['role'] == 'Teacher' ? 'Guru' : 'Admin';

          allActivities.add({
            'id': user['full_name'],
            'type': 'user_registered',
            'title': 'Pengguna Baru',
            'subtitle': '${user['full_name']}($roleText) bergabung',
            'user': user['full_name'],
            'icon': 'person_add',
            'color': 'purple',
            'created_at': user['created_at'],
          });
        }
      } catch (e) {
        print('Error fetching users: $e');
      }

      // Sort all activities by created_at
      allActivities.sort((a, b) {
        final dateA = DateTime.parse(a['created_at']);
        final dateB = DateTime.parse(b['created_at']);
        return dateB.compareTo(dateA);
      });

      // Limit results
      allActivities = allActivities.take(limit).toList();

      // Format time ago for each activity using helper function
      return allActivities.map((activity) {
        return {
          ...activity,
          'timeAgo': _formatTimeAgo(activity['created_at']),
        };
      }).toList();

    } catch (e) {
      print('Error in getSystemActivities: $e');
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

  // Get all exams with their related data for admin
  static Future<List<Map<String, dynamic>>> getAllExams() async {
    try {
      final exams = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            description,
            start_time,
            end_time,
            status,
            randomize_questions,
            show_results_immediately,
            max_attempts,
            created_at,
            updated_at,
            subjects!inner(name),
            classes!inner(name),
            exam_types!inner(name, duration_minutes),
            users!inner(full_name)
          ''')
          .order('created_at', ascending: false);

      // Count questions for each exam
      List<Map<String, dynamic>> examsWithQuestionCount = [];

      for (final exam in exams) {
        final questionCount = await _supabase
            .from('questions')
            .select('id')
            .eq('exam_id', exam['id'])
            .count();

        examsWithQuestionCount.add({
          ...exam,
          'total_questions': questionCount.count,
          'subject_name': exam['subjects']?['name'] ?? 'No Subject',
          'class_name': exam['classes']?['name'] ?? 'No Class',
          'exam_type_name': exam['exam_types']?['name'] ?? 'No Type',
          'created_by_name': exam['users']?['full_name'] ?? 'Unknown',
        });
      }

      return examsWithQuestionCount;
    } catch (e) {
      print('Error fetching all exams: $e');
      return [];
    }
  }

  // Get all subjects for admin
  static Future<List<Map<String, dynamic>>> getAllSubjects() async {
    try {
      final subjects = await _supabase
          .from('subjects')
          .select('id, name, description, created_at')
          .order('name');

      return List<Map<String, dynamic>>.from(subjects);
    } catch (e) {
      print('Error fetching subjects: $e');
      return [];
    }
  }

  // Get all classes for admin
  static Future<List<Map<String, dynamic>>> getAllClasses() async {
    try {
      final classes = await _supabase
          .from('classes')
          .select('id, name, description, grade_level, created_at')
          .order('grade_level', ascending: true);

      return List<Map<String, dynamic>>.from(classes);
    } catch (e) {
      print('Error fetching classes: $e');
      return [];
    }
  }

  // =====================================================
  // USER MANAGEMENT FUNCTIONS (Service Role Key)
  // =====================================================

  // Create new user via Admin API (reverting to working method)
  static Future<Map<String, dynamic>> createUser({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    try {
      debugPrint('Admin: Creating user via Admin API - $email with role $role');

      // Step 1: Create auth user via admin API (working method)
      final userResponse = await _adminClient.auth.admin.createUser(
        AdminUserAttributes(
          email: email,
          password: password,
          emailConfirm: true, // Auto-confirm email
          userMetadata: {
            'full_name': fullName,
            'role': role,
          },
        ),
      );

      final newUser = userResponse.user;
      if (newUser == null) {
        throw Exception('Failed to create auth user');
      }

      debugPrint('Admin: Auth user created - ID: ${newUser.id}');

      // Step 2: Create user profile in users table (only if not exists)
      try {
        await _adminClient.from('users').insert({
          'id': newUser.id,
          'email': email,
          'full_name': fullName,
          'role': role,
          'phone': phone,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });
        debugPrint('Admin: User profile created');
      } catch (e) {
        // Profile might already exist due to trigger, update it instead
        debugPrint('Admin: Profile already exists, updating...');
        await _adminClient.from('users').update({
          'full_name': fullName,
          'role': role,
          'phone': phone,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', newUser.id);
        debugPrint('Admin: User profile updated');
      }

      return {
        'success': true,
        'user': {
          'id': newUser.id,
          'email': email,
          'full_name': fullName,
          'role': role,
          'phone': phone,
        },
        'message': 'User $email created successfully',
      };

    } catch (e) {
      debugPrint('Admin: Error creating user via Admin API - $e');

      // Handle specific error messages
      String errorMessage = 'Failed to create user';
      if (e.toString().contains('duplicate')) {
        errorMessage = 'Email $email already exists';
      } else if (e.toString().contains('weak password')) {
        errorMessage = 'Password is too weak (minimum 6 characters)';
      } else if (e.toString().contains('invalid email')) {
        errorMessage = 'Invalid email format';
      }

      return {
        'success': false,
        'error': errorMessage,
        'message': e.toString(),
      };
    }
  }

  // Fallback: Original admin API method if RPC not available
  static Future<Map<String, dynamic>> createUserViaAdminAPI({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    try {
      debugPrint('Admin: Creating user via Admin API - $email with role $role');

      // Step 1: Create auth user via admin API
      final userResponse = await _adminClient.auth.admin.createUser(
        AdminUserAttributes(
          email: email,
          password: password,
          emailConfirm: true, // Auto-confirm email
          userMetadata: {
            'full_name': fullName,
            'role': role,
          },
        ),
      );

      final newUser = userResponse.user;
      if (newUser == null) {
        throw Exception('Failed to create auth user');
      }

      debugPrint('Admin: Auth user created - ID: ${newUser.id}');

      // Step 2: Create user profile in users table
      final profileResponse = await _adminClient.from('users').insert({
        'id': newUser.id,
        'email': email,
        'full_name': fullName,
        'role': role,
        'phone': phone,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }).select();

      debugPrint('Admin: User profile created');

      return {
        'success': true,
        'user': {
          'id': newUser.id,
          'email': email,
          'full_name': fullName,
          'role': role,
          'phone': phone,
        },
        'message': 'User $email created successfully',
      };

    } catch (e) {
      debugPrint('Admin: Error creating user via Admin API - $e');

      // Handle specific error messages
      String errorMessage = 'Failed to create user';
      if (e.toString().contains('duplicate')) {
        errorMessage = 'Email $email already exists';
      } else if (e.toString().contains('weak password')) {
        errorMessage = 'Password is too weak (minimum 6 characters)';
      } else if (e.toString().contains('invalid email')) {
        errorMessage = 'Invalid email format';
      }

      return {
        'success': false,
        'error': errorMessage,
        'message': e.toString(),
      };
    }
  }

  // Get all users (admin bypass RLS)
  static Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      debugPrint('Admin: Fetching all users');

      final response = await _adminClient
          .from('users')
          .select('''
            id,
            email,
            full_name,
            role,
            phone,
            created_at,
            updated_at
          ''')
          .order('created_at', ascending: false);

      debugPrint('Admin: Retrieved ${response.length} users');
      return List<Map<String, dynamic>>.from(response);

    } catch (e) {
      debugPrint('Admin: Error fetching users - $e');
      return [];
    }
  }

  // Update user role and profile
  static Future<Map<String, dynamic>> updateUser({
    required String userId,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    try {
      debugPrint('Admin: Updating user - ID: $userId, Role: $role');

      // Update users table
      final response = await _adminClient
          .from('users')
          .update({
            'full_name': fullName,
            'role': role,
            'phone': phone,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId)
          .select();

      if (response.isEmpty) {
        throw Exception('User not found');
      }

      // Also update auth metadata
      await _adminClient.auth.admin.updateUserById(
        userId,
        attributes: AdminUserAttributes(
          userMetadata: {
            'full_name': fullName,
            'role': role,
          },
        ),
      );

      debugPrint('Admin: User updated successfully');

      return {
        'success': true,
        'user': response.first,
        'message': 'User updated successfully',
      };

    } catch (e) {
      debugPrint('Admin: Error updating user - $e');
      return {
        'success': false,
        'error': 'Failed to update user: $e',
      };
    }
  }

  // Delete user (both auth and users table)
  static Future<Map<String, dynamic>> deleteUser(String userId) async {
    try {
      debugPrint('Admin: Deleting user - ID: $userId');

      // Delete from users table first
      await _adminClient.from('users').delete().eq('id', userId);

      // Delete from auth
      await _adminClient.auth.admin.deleteUser(userId);

      debugPrint('Admin: User deleted successfully');

      return {
        'success': true,
        'message': 'User deleted successfully',
      };

    } catch (e) {
      debugPrint('Admin: Error deleting user - $e');
      return {
        'success': false,
        'error': 'Failed to delete user: $e',
      };
    }
  }

  // Reset user password
  static Future<Map<String, dynamic>> resetUserPassword(String userId, String newPassword) async {
    try {
      debugPrint('Admin: Resetting password for user - ID: $userId');

      await _adminClient.auth.admin.updateUserById(
        userId,
        attributes: AdminUserAttributes(
          password: newPassword,
        ),
      );

      debugPrint('Admin: Password reset successful');

      return {
        'success': true,
        'message': 'Password reset successful',
      };

    } catch (e) {
      debugPrint('Admin: Error resetting password - $e');
      return {
        'success': false,
        'error': 'Failed to reset password: $e',
      };
    }
  }

  // Verify admin permissions (check if current user is admin)
  static Future<bool> isCurrentUserAdmin() async {
    try {
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) return false;

      final response = await Supabase.instance.client
          .from('users')
          .select('role')
          .eq('id', currentUser.id)
          .single();

      return response['role'] == 'Admin';
    } catch (e) {
      debugPrint('Admin: Error checking admin permissions - $e');
      return false;
    }
  }

  // Generate random password untuk new users
  static String generateRandomPassword({int length = 8}) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#\$%^&*';
    final random = DateTime.now().millisecondsSinceEpoch;
    String password = '';

    for (int i = 0; i < length; i++) {
      password += chars[(random + i) % chars.length];
    }

    return password;
  }

  // Create user dengan auto-generated password
  static Future<Map<String, dynamic>> createUserWithAutoPassword({
    required String email,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    final password = generateRandomPassword();

    final result = await createUser(
      email: email,
      password: password,
      fullName: fullName,
      role: role,
      phone: phone,
    );

    if (result['success'] == true) {
      result['generated_password'] = password;
    }

    return result;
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
}
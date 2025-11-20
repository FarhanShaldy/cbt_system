import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  static final SupabaseClient _supabase = Supabase.instance.client;
  static final SupabaseClient _adminClient = SupabaseClient(
    'https://ajwibhjevezggszfmbyj.supabase.co', // Your Project URL
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFqd2liaGpldmV6Z2dzemZtYnlqIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc2MTczODE0MCwiZXhwIjoyMDc3MzE0MTQwfQ.PdLbmuJE0U7mzvn9PXPs4Gk-8WQ_XF5_rY3PLbBVgp0' // Service Role Key
  );
  static User? get currentUser => _supabase.auth.currentUser;

  // Initialize Supabase
  static Future<void> initialize() async {
    await Supabase.initialize(
      url:
          'https://ajwibhjevezggszfmbyj.supabase.co', // Replace with your Supabase URL
      anonKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFqd2liaGpldmV6Z2dzemZtYnlqIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjE3MzgxNDAsImV4cCI6MjA3NzMxNDE0MH0.LcqOmzoxh4iQgao5TvrGp68nLa7Z1gv_yReVUprUJCM', // Replace with your Supabase anon key
    );
  }

  // Sign up with email and password
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role, // 'Student', 'Teacher', or 'Admin'
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': fullName, 'role': role},
      );

      // Try to create user profile manually as fallback
      // Primary method should be the database trigger, but we keep this as backup
      if (response.user != null) {
        try {
          // Wait a moment for the trigger to fire
          await Future.delayed(const Duration(milliseconds: 500));

          // Check if profile was created by trigger
          final existingProfile = await _supabase
              .from('users')
              .select('id')
              .eq('id', response.user!.id)
              .maybeSingle();

          // If not created by trigger, create it manually
          if (existingProfile == null) {
            await _supabase.rpc('sync_existing_user', params: {
              'user_id': response.user!.id,
              'user_email': email,
              'full_name': fullName,
              'user_role': role,
            });
          }
        } catch (profileError) {
          // Log error but don't fail the signup
          debugPrint('Warning: Profile creation failed: $profileError');
        }
      }

      return response;
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Sign in with email and password
  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      debugPrint('AuthService: Attempting sign in for $email');

      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      debugPrint('AuthService: Sign in response: ${response.user?.email}');
      debugPrint('AuthService: Session: ${response.session?.accessToken?.substring(0, 10)}...');

      if (response.user != null) {
        debugPrint('AuthService: User found: ${response.user!.id}');
      } else {
        debugPrint('AuthService: No user in response');
      }

      return response;
    } catch (e) {
      debugPrint('AuthService: Sign in error: $e');
      throw _handleAuthError(e);
    }
  }

  // Sign out
  static Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Reset password
  static Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Get current user role from database
  static Future<String?> getUserRole() async {
    try {
      if (currentUser == null) return null;

      // Use regular client with fixed RLS policies
      final response = await _supabase
          .from('users')
          .select('role')
          .eq('id', currentUser!.id)
          .single();

      return response['role'] as String?;
    } catch (e) {
      debugPrint('Error getting user role: $e');
      return null;
    }
  }

  // Get current user profile
  static Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      if (currentUser == null) return null;

      // Use regular client with fixed RLS policies
      // Get user role first to determine if we need class information
      final userResponse = await _supabase
          .from('users')
          .select('role')
          .eq('id', currentUser!.id)
          .single();

      if (userResponse['role'] == 'Student') {
        // For students, also fetch class information
        final response = await _supabase
            .from('users')
            .select('''
              id,
              email,
              full_name,
              role,
              phone,
              created_at,
              updated_at,
              students!inner(
                class_id,
                classes!inner(
                  name,
                  grade_level
                )
              )
            ''')
            .eq('id', currentUser!.id)
            .single();

        // Flatten the nested structure for easier access
        final flattenedData = Map<String, dynamic>.from(response);
        if (response['students'] != null && response['students'].isNotEmpty) {
          final studentData = response['students'][0];
          flattenedData['class_id'] = studentData['class_id'];
          if (studentData['classes'] != null) {
            flattenedData['class_name'] = studentData['classes']['name'];
            flattenedData['grade_level'] = studentData['classes']['grade_level'];
          }
        }
        // Remove the nested structure to keep it clean
        flattenedData.remove('students');

        return flattenedData;
      } else {
        // For teachers and admins, return basic user info
        final response = await _supabase
            .from('users')
            .select()
            .eq('id', currentUser!.id)
            .single();
        return response;
      }
    } catch (e) {
      debugPrint('Error getting user profile: $e');
      return null;
    }
  }

  // Update user profile
  static Future<void> updateUserProfile(Map<String, dynamic> data) async {
    try {
      if (currentUser == null) throw Exception('No authenticated user');

      await _supabase.from('users').update(data).eq('id', currentUser!.id);
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Listen to authentication state changes
  static Stream<AuthState> get authStateStream =>
      _supabase.auth.onAuthStateChange;

  // Handle authentication errors
  static String _handleAuthError(dynamic error) {
    debugPrint('Auth Error Details: $error'); // Debug log

    if (error is AuthException) {
      debugPrint('Auth Error Message: ${error.message}'); // Debug log

      switch (error.message) {
        case 'Invalid login credentials':
          return 'Email atau password salah';
        case 'User already registered':
          return 'Email sudah terdaftar';
        case 'Password should be at least 6 characters':
          return 'Password minimal 6 karakter';
        case 'Unable to validate email address: invalid format':
          return 'Format email tidak valid';
        case 'Invalid login credentials: Email not confirmed':
          return 'Email belum diverifikasi. Silakan cek inbox.';
        case 'User not found':
          return 'User tidak ditemukan';
        default:
          return error.message;
      }
    }
    return 'Terjadi kesalahan: ${error.toString()}';
  }

  // Check if current user has specific role
  static Future<bool> hasRole(String requiredRole) async {
    final userRole = await getUserRole();
    return userRole == requiredRole;
  }

  // Check if current user is admin
  static Future<bool> isAdmin() async {
    return await hasRole('Admin');
  }

  // Check if current user is teacher
  static Future<bool> isTeacher() async {
    return await hasRole('Teacher');
  }

  // Check if current user is student
  static Future<bool> isStudent() async {
    return await hasRole('Student');
  }

  // Get teacher's classes (for teachers)
  static Future<List<Map<String, dynamic>>> getTeacherClasses() async {
    try {
      if (currentUser == null) throw Exception('No authenticated user');

      // Use regular client with fixed RLS policies
      final response = await _supabase
          .from('teacher_courses')
          .select('classes(*)')
          .eq('teacher_id', currentUser!.id);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting teacher classes: $e');
      return [];
    }
  }

  // Get student's class
  static Future<Map<String, dynamic>?> getStudentClass() async {
    try {
      if (currentUser == null) return null;

      // Use regular client with fixed RLS policies
      final response = await _supabase
          .from('students')
          .select('classes(*)')
          .eq('user_id', currentUser!.id)
          .maybeSingle();

      // Return null if no student record or no class assignment found
      if (response == null || response['classes'] == null) {
        debugPrint('No student class assignment found for user: ${currentUser!.id}');
        return null;
      }

      return response['classes'];
    } catch (e) {
      debugPrint('Error getting student class: $e');
      return null;
    }
  }
}

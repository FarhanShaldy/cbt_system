// ══════════════════════════════════════════════════════════════
// FILE   : admin_user_service.dart
// DOMAIN : User Management
// Methods: getAllUsers, createUser, createUserViaAdminAPI,
//          updateUser, deleteUser, resetUserPassword,
//          isCurrentUserAdmin, generateRandomPassword,
//          createUserWithAutoPassword
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminUserService {
  static SupabaseClient get _adminClient => SupabaseClient(
    dotenv.env['SUPABASE_URL']!,
    dotenv.env['SUPABASE_SERVICE_ROLE_KEY']!,
  );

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

  // Create new user via Admin API
  static Future<Map<String, dynamic>> createUser({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    try {
      debugPrint('Admin: Creating user via Admin API - $email with role $role');

      final userResponse = await _adminClient.auth.admin.createUser(
        AdminUserAttributes(
          email: email,
          password: password,
          emailConfirm: true,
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

      final userResponse = await _adminClient.auth.admin.createUser(
        AdminUserAttributes(
          email: email,
          password: password,
          emailConfirm: true,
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

      await _adminClient.from('users').insert({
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

  // Update user role and profile
  static Future<Map<String, dynamic>> updateUser({
    required String userId,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    try {
      debugPrint('Admin: Updating user - ID: $userId, Role: $role');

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

      await _adminClient.from('users').delete().eq('id', userId);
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
        attributes: AdminUserAttributes(password: newPassword),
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

  // Verify admin permissions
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

  // Generate random password for new users
  static String generateRandomPassword({int length = 8}) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#\$%^&*';
    final random = DateTime.now().millisecondsSinceEpoch;
    String password = '';
    for (int i = 0; i < length; i++) {
      password += chars[(random + i) % chars.length];
    }
    return password;
  }

  // Create user with auto-generated password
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
}

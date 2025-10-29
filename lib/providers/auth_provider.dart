import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated }

enum UserRole { student, teacher, admin, none }

class AuthProvider extends ChangeNotifier {
  
  AuthStatus _status = AuthStatus.initial;
  User? _user;
  UserRole _role = UserRole.none;
  Map<String, dynamic>? _userProfile;
  String? _errorMessage;

  // Getters
  AuthStatus get status => _status;
  User? get user => _user;
  UserRole get role => _role;
  Map<String, dynamic>? get userProfile => _userProfile;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isLoading => _status == AuthStatus.loading;

  // Constructor
  AuthProvider() {
    _initializeAuth();
  }

  // Initialize authentication state
  Future<void> _initializeAuth() async {
    _status = AuthStatus.loading;
    notifyListeners();

    try {
      // Listen to auth state changes
      AuthService.authStateStream.listen((authState) async {
        _user = authState.session?.user;

        if (_user != null) {
          await _loadUserRoleAndProfile();
          _status = AuthStatus.authenticated;
        } else {
          _role = UserRole.none;
          _userProfile = null;
          _status = AuthStatus.unauthenticated;
        }

        notifyListeners();
      });
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  // Load user role and profile
  Future<void> _loadUserRoleAndProfile() async {
    try {
      _userProfile = await AuthService.getUserProfile();

      final roleString = await AuthService.getUserRole();
      _role = _parseUserRole(roleString);
    } catch (e) {
      debugPrint('Error loading user role and profile: $e');

      // Check if this is an RLS policy recursion error
      if (e.toString().contains('infinite recursion detected in policy')) {
        debugPrint('RLS policy recursion detected - user profile may not exist in users table');
        _errorMessage = 'Profil pengguna tidak ditemukan. Silakan hubungi administrator.';
      } else {
        _errorMessage = 'Gagal memuat data pengguna: $e';
      }

      _role = UserRole.none;
      _userProfile = null;
    }
  }

  // Parse user role string to enum
  UserRole _parseUserRole(String? roleString) {
    switch (roleString) {
      case 'Student':
        return UserRole.student;
      case 'Teacher':
        return UserRole.teacher;
      case 'Admin':
        return UserRole.admin;
      default:
        return UserRole.none;
    }
  }

  // Sign up
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final roleString = _roleToString(role);
      await AuthService.signUp(
        email: email,
        password: password,
        fullName: fullName,
        role: roleString,
      );

      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  // Sign in
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      await AuthService.signIn(email: email, password: password);
      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  // Sign out
  Future<void> signOut() async {
    _status = AuthStatus.loading;
    notifyListeners();

    try {
      await AuthService.signOut();
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  // Reset password
  Future<bool> resetPassword(String email) async {
    _errorMessage = null;
    notifyListeners();

    try {
      await AuthService.resetPassword(email);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Update user profile
  Future<bool> updateProfile(Map<String, dynamic> data) async {
    _errorMessage = null;
    notifyListeners();

    try {
      await AuthService.updateUserProfile(data);

      // Refresh user profile
      await _loadUserRoleAndProfile();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Check if user has specific role
  bool hasRole(UserRole requiredRole) {
    return _role == requiredRole;
  }

  // Check if user is admin
  bool get isAdmin => _role == UserRole.admin;

  // Check if user is teacher
  bool get isTeacher => _role == UserRole.teacher;

  // Check if user is student
  bool get isStudent => _role == UserRole.student;

  // Get user display name
  String get displayName {
    if (_userProfile != null && _userProfile!['full_name'] != null) {
      return _userProfile!['full_name'] as String;
    }
    return _user?.email ?? 'Unknown User';
  }

  // Get user email
  String get email => _user?.email ?? '';

  // Convert role enum to string
  String _roleToString(UserRole role) {
    switch (role) {
      case UserRole.student:
        return 'Student';
      case UserRole.teacher:
        return 'Teacher';
      case UserRole.admin:
        return 'Admin';
      default:
        return 'Student';
    }
  }

  // Refresh user data
  Future<void> refreshUserData() async {
    if (_user != null) {
      await _loadUserRoleAndProfile();
      notifyListeners();
    }
  }

  // Check if user can access specific features
  bool canCreateExams() => isTeacher || isAdmin;
  bool canManageUsers() => isAdmin;
  bool canTakeExams() => isStudent;
  bool canViewReports() => isTeacher || isAdmin;
  bool canMonitorExams() => isTeacher || isAdmin;
}

// Provider for the auth provider
final authProviderProvider = ChangeNotifierProvider<AuthProvider>((ref) {
  return AuthProvider();
});
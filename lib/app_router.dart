import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login/login_screen.dart';
import 'screens/auth/register/register_screen.dart';
import 'screens/student/exam_list/exam_list_screen.dart';
import 'screens/student/exam/exam_screen.dart';
import 'screens/student/exam_result/exam_result_screen.dart';
import 'screens/student/dashboard/dashboard_screen.dart';
import 'screens/student/student_results/student_results_screen.dart';
import 'screens/student/student_result_detail/student_result_detail_screen.dart';
import 'screens/student/student_course/student_course_screen.dart';
import 'screens/student/student_subject_detail/student_subject_detail_screen.dart';
import 'screens/student/answer_review/answer_review_screen.dart';
import 'screens/teacher/dashboard/dashboard_screen.dart';
import 'screens/teacher/exam_creation/exam_creation_screen.dart';
import 'screens/teacher/exam_import_screen.dart';
import 'screens/teacher/exams/exams_screen.dart';
import 'screens/teacher/exam_detail/exam_detail_screen.dart';
import 'screens/teacher/exam_edit/exam_edit_screen.dart';
import 'screens/teacher/exam_monitor/exam_monitor_screen.dart';
import 'screens/teacher/subjects/subjects_screen.dart';
import 'screens/teacher/subjects/subject_detail_screen.dart';
import 'screens/teacher/supervision/supervision_screen.dart';
import 'screens/teacher/class_assessment/class_assessment_screen.dart';
import 'screens/teacher/question_bank_screen.dart';
import 'screens/teacher/results_screen.dart';
import 'screens/teacher/manual_review/manual_review_screen.dart';
import 'screens/admin/dashboard/dashboard_screen.dart';
import 'screens/admin/exams/exams_screen.dart';
import 'screens/admin/exam_edit/exam_edit_screen.dart';
import 'screens/admin/exam_monitor/exam_monitor_screen.dart';
import 'screens/admin/admin_question_bank.dart';
import 'screens/admin/exam_detail/exam_detail_screen.dart';
import 'screens/admin/user_management/user_management_screen.dart';
import 'screens/admin/user_detail/user_detail_screen.dart';
import 'screens/admin/class_management/class_management_screen.dart';
import 'screens/admin/class_detail/class_detail_screen.dart';
import 'screens/admin/jurusan_management/jurusan_management_screen.dart';
import 'screens/admin/teacher_assignment/teacher_assignment_screen.dart';
import 'screens/admin/admin_screens.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/splash_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authProvider = ref.watch(authProviderProvider);

  return GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final isAuthenticated = authProvider.isAuthenticated;
      final isLoading = authProvider.isLoading;
      final role = authProvider.role;
      final isGoingToAuth = state.uri.path.startsWith('/auth');
      final isGoingToSplash = state.uri.path == '/splash';

      // Debug log untuk tracking
      debugPrint('GoRouter: Path=${state.uri.path}, Authenticated=$isAuthenticated, Loading=$isLoading, Role=$role');

      // If still loading, don't redirect - wait for auth state to settle
      if (isLoading) {
        debugPrint('GoRouter: Still loading auth state, waiting...');
        return null; // Stay on current path while loading
      }

      // If not authenticated and not going to auth or splash, redirect to login
      if (!isAuthenticated && !isGoingToAuth && !isGoingToSplash) {
        debugPrint('GoRouter: Not authenticated, redirecting to login');
        return '/auth/login';
      }

      // If authenticated and going to auth or splash, redirect based on role
      if (isAuthenticated && (isGoingToAuth || isGoingToSplash)) {
        debugPrint('GoRouter: Authenticated, redirecting based on role: $role');
        switch (role) {
          case UserRole.student:
            return '/student/dashboard';
          case UserRole.teacher:
            return '/teacher/dashboard';
          case UserRole.admin:
            return '/admin/dashboard';
          default:
            debugPrint('GoRouter: No valid role, redirecting to login');
            return '/auth/login';
        }
      }

      // Role-based route protection
      if (isAuthenticated) {
        final location = state.uri.path;

        // Student routes
        if (location.startsWith('/student') && !authProvider.isStudent) {
          return _getDashboardForRole(authProvider.role);
        }

        // Teacher routes
        if (location.startsWith('/teacher') && !authProvider.isTeacher && !authProvider.isAdmin) {
          return _getDashboardForRole(authProvider.role);
        }

        // Admin routes
        if (location.startsWith('/admin') && !authProvider.isAdmin) {
          return _getDashboardForRole(authProvider.role);
        }
      }

      return null;
    },
    routes: [
      // Splash screen
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // Authentication routes
      GoRoute(
        path: '/auth',
        name: 'auth',
        redirect: (context, state) {
          final isAuthenticated = authProvider.isAuthenticated;
          if (isAuthenticated) {
            return _getDashboardForRole(authProvider.role);
          }
          return null;
        },
        routes: [
          GoRoute(
            path: 'login',
            name: 'login',
            builder: (context, state) => const LoginScreen(),
          ),
          GoRoute(
            path: 'register',
            name: 'register',
            builder: (context, state) => const RegisterScreen(),
          ),
        ],
      ),

      // Student routes
      GoRoute(
        path: '/student',
        redirect: (context, state) {
          if (!authProvider.isStudent) {
            return _getDashboardForRole(authProvider.role);
          }
          return null;
        },
        routes: [
          GoRoute(
            path: 'dashboard',
            name: 'student_dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: 'exams',
            name: 'student_exams',
            builder: (context, state) => const ExamListScreen(),
          ),
          GoRoute(
            path: 'exam/:examId',
            name: 'student_exam',
            builder: (context, state) {
              final examId = state.pathParameters['examId']!;
              return ExamScreen(examId: examId);
            },
          ),
          GoRoute(
            path: 'exam/:examId/result',
            name: 'student_exam_result',
            builder: (context, state) {
              final examId = state.pathParameters['examId']!;
              return ExamResultScreen(examId: examId);
            },
          ),
          GoRoute(
            path: 'results',
            name: 'student_results',
            builder: (context, state) => const StudentResultsScreen(),
          ),
          GoRoute(
            path: 'result/:resultId',
            name: 'student_result_detail',
            builder: (context, state) {
              final resultId = state.pathParameters['resultId']!;
              return StudentResultDetailScreen(resultId: resultId);
            },
          ),
          GoRoute(
            path: 'review/:resultId',
            name: 'student_answer_review',
            builder: (context, state) {
              final resultId = state.pathParameters['resultId']!;
              return StudentAnswerReviewScreen(resultId: resultId);
            },
          ),
          GoRoute(
            path: 'profile',
            name: 'student_profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: 'courses',
            name: 'student_courses',
            builder: (context, state) => const StudentCourseScreen(),
            routes: [
              GoRoute(
                path: ':subjectId',
                name: 'student_subject_detail',
                builder: (context, state) {
                  final subjectId = state.pathParameters['subjectId']!;
                  return StudentSubjectDetailScreen(subjectId: subjectId);
                },
              ),
            ],
          ),
        ],
      ),

      // Teacher routes
      GoRoute(
        path: '/teacher',
        redirect: (context, state) {
          if (!authProvider.isTeacher && !authProvider.isAdmin) {
            return _getDashboardForRole(authProvider.role);
          }
          return null;
        },
        routes: [
          GoRoute(
            path: 'dashboard',
            name: 'teacher_dashboard',
            builder: (context, state) => const TeacherDashboardScreen(),
          ),
          GoRoute(
            path: 'exams',
            name: 'teacher_exams',
            builder: (context, state) => const TeacherExamsScreen(),
          ),
          GoRoute(
            path: 'exams/create',
            name: 'teacher_exam_create',
            builder: (context, state) => const ExamCreationScreen(),
          ),
          GoRoute(
            path: 'exams/import',
            name: 'teacher_exam_import',
            builder: (context, state) => const ExamImportScreen(),
          ),
          GoRoute(
            path: 'exams/:examId',
            name: 'teacher_exam_details',
            builder: (context, state) {
              final examId = state.pathParameters['examId']!;
              return TeacherExamDetailScreen(examId: examId);
            },
          ),
          GoRoute(
            path: 'exams/:examId/edit',
            name: 'teacher_exam_edit',
            builder: (context, state) {
              final examId = state.pathParameters['examId']!;
              return TeacherExamEditScreen(examId: examId);
            },
          ),
          GoRoute(
            path: 'exams/:examId/monitor',
            name: 'exam_monitor',
            builder: (context, state) {
              final examId = state.pathParameters['examId']!;
              return ExamMonitorScreen(examId: examId);
            },
          ),
          GoRoute(
            path: 'exams/:examId/manual-review/:resultId',
            name: 'teacher_manual_review',
            builder: (context, state) {
              final examId = state.pathParameters['examId']!;
              final resultId = state.pathParameters['resultId']!;
              return ManualReviewScreen(examId: examId, resultId: resultId);
            },
          ),
          GoRoute(
            path: 'subjects',
            name: 'teacher_subjects',
            builder: (context, state) => const SubjectsScreen(),
          ),
          GoRoute(
            path: 'subjects/:subjectId',
            name: 'teacher_subject_detail',
            builder: (context, state) {
              final subjectId = state.pathParameters['subjectId']!;
              final subject = state.extra as Map<String, dynamic>?;
              return SubjectDetailScreen(
                  subjectId: subjectId, subject: subject);
            },
          ),
          GoRoute(
            path: 'subjects/:subjectId/classes/:classId',
            name: 'teacher_class_assessment',
            builder: (context, state) {
              final subjectId = state.pathParameters['subjectId']!;
              final classId = state.pathParameters['classId']!;
              final extra =
                  (state.extra as Map?)?.cast<String, dynamic>() ?? {};
              return ClassAssessmentScreen(
                subjectId: subjectId,
                classId: classId,
                subjectName: extra['subjectName'] as String? ?? '',
                className: extra['className'] as String? ?? '',
                gradeLevel: extra['gradeLevel'] as int?,
              );
            },
          ),
          GoRoute(
            path: 'supervision',
            name: 'teacher_supervision',
            builder: (context, state) => const SupervisionScreen(),
          ),
          GoRoute(
            path: 'questions',
            name: 'teacher_questions',
            builder: (context, state) => const QuestionBankScreen(),
          ),
          GoRoute(
            path: 'results',
            name: 'teacher_results',
            builder: (context, state) => const ResultsScreen(),
          ),
          GoRoute(
            path: 'profile',
            name: 'teacher_profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),

      // Admin routes
      GoRoute(
        path: '/admin',
        redirect: (context, state) {
          if (!authProvider.isAdmin) {
            return _getDashboardForRole(authProvider.role);
          }
          return null;
        },
        routes: [
          GoRoute(
            path: 'dashboard',
            name: 'admin_dashboard',
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: 'questions',
            name: 'admin_questions',
            builder: (context, state) => const AdminQuestionBankScreen(),
          ),
          GoRoute(
            path: 'users',
            name: 'admin_users',
            builder: (context, state) => const UserManagementScreen(),
          ),
          GoRoute(
            path: 'user-detail/:userId',
            name: 'admin_user_detail',
            builder: (context, state) {
              final userId = state.pathParameters['userId']!;
              return UserDetailScreen(userId: userId);
            },
          ),
          GoRoute(
            path: 'exams',
            name: 'admin_exams',
            builder: (context, state) => const AdminExamsScreen(),
            routes: [
              GoRoute(
                path: ':examId',
                name: 'admin_exam_detail',
                builder: (context, state) {
                  final examId = state.pathParameters['examId']!;
                  return AdminExamDetailScreen(examId: examId);
                },
              ),
              GoRoute(
                path: ':examId/edit',
                name: 'admin_exam_edit',
                builder: (context, state) {
                  final examId = state.pathParameters['examId']!;
                  return AdminExamEditScreen(examId: examId);
                },
              ),
              GoRoute(
                path: ':examId/monitor',
                name: 'admin_exam_monitor',
                builder: (context, state) {
                  final examId = state.pathParameters['examId']!;
                  return AdminExamMonitorScreen(examId: examId);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'classes',
            name: 'admin_classes',
            builder: (context, state) => const ClassManagementScreen(),
          ),
          GoRoute(
            path: 'class-detail/:classId',
            name: 'admin_class_detail',
            builder: (context, state) {
              final classId = state.pathParameters['classId']!;
              return ClassDetailScreen(classId: classId);
            },
          ),
          GoRoute(
            path: 'jurusan',
            name: 'admin_jurusan',
            builder: (context, state) => const JurusanManagementScreen(),
          ),
          GoRoute(
            path: 'teacher-assignment',
            name: 'admin_teacher_assignment',
            builder: (context, state) => const TeacherAssignmentScreen(),
          ),
          GoRoute(
            path: 'settings',
            name: 'admin_settings',
            builder: (context, state) => const SystemSettingsScreen(),
          ),
          GoRoute(
            path: 'profile',
            name: 'admin_profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: AppTheme.materialRed,
            ),
            const SizedBox(height: 16),
            Text(
              'Halaman tidak ditemukan',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'URL: ${state.uri.path}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                if (authProvider.isAuthenticated) {
                  context.go(_getDashboardForRole(authProvider.role));
                } else {
                  context.go('/auth/login');
                }
              },
              child: const Text('Kembali ke Beranda'),
            ),
          ],
        ),
      ),
    ),
  );
});


// Get dashboard route based on user role
String _getDashboardForRole(UserRole role) {
  switch (role) {
    case UserRole.student:
      return '/student/dashboard';
    case UserRole.teacher:
      return '/teacher/dashboard';
    case UserRole.admin:
      return '/admin/dashboard';
    default:
      return '/auth/login';
  }
}
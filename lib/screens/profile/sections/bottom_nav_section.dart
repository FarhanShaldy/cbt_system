// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation
// Fungsi : BottomNavigationBar sesuai role pengguna
//          (student: 4 tab, teacher: 3 tab, admin: 5 tab)
// State  : authProviderProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/notification_provider.dart';

class BottomNavSection extends ConsumerWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProviderProvider);

    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: _getCurrentTabIndex(auth.role),
      onTap: (index) => _handleTap(index, auth, context, ref),
      items: _buildItems(auth.role),
    );
  }

  int _getCurrentTabIndex(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 4; // 5 tabs: Dashboard, User, Kelas, Ujian, Profile
      case UserRole.teacher:
        return 2; // 3 tabs: Dashboard, Ujian, Profile
      case UserRole.student:
        return 3; // 4 tabs: Dashboard, Ujian, Mata Pelajaran, Profile
      default:
        return 2;
    }
  }

  void _handleTap(
      int index, dynamic auth, BuildContext context, WidgetRef ref) {
    switch (index) {
      case 0:
        if (auth.isStudent) {
          context.go('/student/dashboard');
        } else if (auth.isTeacher) {
          context.go('/teacher/dashboard');
        } else if (auth.isAdmin) {
          context.go('/admin/dashboard');
        }
        break;
      case 1:
        if (auth.isStudent) {
          context.go('/student/exams');
        } else if (auth.isTeacher) {
          context.go('/teacher/exams');
        } else if (auth.isAdmin) {
          context.go('/admin/users');
        }
        break;
      case 2:
        if (auth.isStudent) {
          context.go('/student/courses');
        } else if (auth.isTeacher) {
          ref.read(notificationProvider.notifier).showInfo(
                'Anda sudah di halaman Profile',
              );
        } else if (auth.isAdmin) {
          context.go('/admin/classes');
        }
        break;
      case 3:
        if (auth.isAdmin) {
          context.go('/admin/exams');
        }
        // student: sudah di Profile, tidak perlu navigasi
        break;
      // case 4: admin Profile — sudah di halaman ini
    }
  }

  List<BottomNavigationBarItem> _buildItems(UserRole role) {
    if (role == UserRole.admin) {
      return const [
        BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
        BottomNavigationBarItem(
            icon: Icon(Icons.people_outline), label: 'User'),
        BottomNavigationBarItem(
            icon: Icon(Icons.class_outlined), label: 'Kelas'),
        BottomNavigationBarItem(
            icon: Icon(Icons.quiz_outlined), label: 'Ujian'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_outline), label: 'Profile'),
      ];
    } else if (role == UserRole.teacher) {
      return const [
        BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
        BottomNavigationBarItem(
            icon: Icon(Icons.quiz_outlined), label: 'Ujian'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_outline), label: 'Profile'),
      ];
    } else {
      return const [
        BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
        BottomNavigationBarItem(
            icon: Icon(Icons.quiz_outlined), label: 'Ujian'),
        BottomNavigationBarItem(
            icon: Icon(Icons.menu_book), label: 'Mata Pelajaran'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_outline), label: 'Profile'),
      ];
    }
  }
}

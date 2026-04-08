// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation
// Fungsi : BottomNavigationBar dengan 4 item navigasi student
// State  : Tidak menggunakan studentCourseProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BottomNavSection extends ConsumerWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomNavigationBar(
      currentIndex: 2, // tab Mata Pelajaran
      onTap: (index) {
        switch (index) {
          case 0:
            context.go('/student/dashboard');
          case 1:
            context.go('/student/exams');
          case 2:
            break; // Sudah di halaman ini
          case 3:
            context.go('/student/profile');
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.quiz_outlined),
          label: 'Ujian',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.menu_book),
          label: 'Mata Pelajaran',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }
}

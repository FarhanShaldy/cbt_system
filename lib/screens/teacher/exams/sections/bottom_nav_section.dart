// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation (mobile only)
// Fungsi : BottomNavigationBar dengan 3 tab, currentIndex=1 (Ujian)
// State  : (tidak ada — hanya navigasi)
// Methods: _handleNavigation()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BottomNavSection extends ConsumerWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomNavigationBar(
      currentIndex: 1, // tab Ujian
      onTap: (index) => _handleNavigation(context, index),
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
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }

  void _handleNavigation(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/teacher/dashboard');
        break;
      case 1:
        // Sudah di halaman ini
        break;
      case 2:
        context.go('/teacher/profile');
        break;
    }
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation
// Fungsi : Menampilkan AdminBottomNavigation dengan index aktif = 3
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../widgets/admin_bottom_navigation.dart';

class BottomNavSection extends StatelessWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminBottomNavigation(currentIndex: 3);
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation (mobile only)
// Fungsi : Wrapper AdminBottomNavigation untuk Admin Dashboard (index 0)
// State  : (tidak ada)
// Methods: (tidak ada)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../widgets/admin_bottom_navigation.dart';

class BottomNavSection extends ConsumerWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const AdminBottomNavigation(currentIndex: 0);
  }
}

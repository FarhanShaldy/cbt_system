// ══════════════════════════════════════════════════════════════
// FILE   : profile_screen.dart
// Fungsi : Entry point halaman Profile (semua role)
//          Layout mobile: AppBar + sections + BottomNav
//          Layout web   : AppBar + sections (tanpa nav/logout)
// Provider: authProviderProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import 'sections/profile_header_section.dart';
import 'sections/profile_info_section.dart';
import 'sections/profile_actions_section.dart';
import 'sections/bottom_nav_section.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final body = SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      child: Column(
        children: const [
          ProfileHeaderSection(),
          SizedBox(height: AppTheme.spacingLg),
          ProfileInfoSection(),
          SizedBox(height: AppTheme.spacingLg),
          ProfileActionsSection(showLogout: false),
        ],
      ),
    );

    final mobileBody = SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      child: Column(
        children: const [
          ProfileHeaderSection(),
          SizedBox(height: AppTheme.spacingLg),
          ProfileInfoSection(),
          SizedBox(height: AppTheme.spacingLg),
          ProfileActionsSection(showLogout: true),
        ],
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: mobileBody,
        bottomNavigationBar: const BottomNavSection(),
      ),
      webChild: Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: body,
      ),
    );
  }
}

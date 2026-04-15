// ══════════════════════════════════════════════════════════════
// FILE   : user_detail_screen.dart
// Fungsi : Entry point halaman Detail User
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: userDetailProvider (family — key: userId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'user_detail_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/role_specific_section.dart';
import 'sections/user_info/user_info_section.dart';

class UserDetailScreen extends ConsumerWidget {
  final String userId;

  const UserDetailScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(userDetailProvider(userId));

    Widget buildBody() {
      if (state.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          children: [
            UserInfoSection(userId: userId),
            const SizedBox(height: AppTheme.spacingMd),
            RoleSpecificSection(userId: userId),
            const SizedBox(height: AppTheme.spacingLg),
          ],
        ),
      );
    }

    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail User'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin/users'),
          tooltip: 'Kembali',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(userDetailProvider(userId).notifier).loadUserDetails(),
          ),
        ],
      ),
      body: buildBody(),
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail User'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(userDetailProvider(userId).notifier).loadUserDetails(),
          ),
        ],
      ),
      body: buildBody(),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }
}

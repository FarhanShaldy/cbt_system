// ══════════════════════════════════════════════════════════════
// FILE   : user_management_screen.dart
// Fungsi : Entry point halaman Manajemen User
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: userManagementProvider
// Note   : searchController dipegang screen karena merupakan
//          infrastruktur UI, bukan business state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'user_management_notifier.dart';
import 'sections/search_filter_section.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/user_list/user_list_section.dart';
import 'sections/user_list/add_user_dialog.dart';

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});

  @override
  ConsumerState<UserManagementScreen> createState() =>
      _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  // Controller milik screen karena ini infrastruktur UI
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Sambungkan controller ke notifier — saat teks berubah, panggil notifier
    _searchController.addListener(() {
      ref.read(userManagementProvider.notifier).updateSearch(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen User'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(userManagementProvider.notifier).loadUsers(),
          ),
        ],
      ),
      body: Column(
        children: [
          SearchFilterSection(searchController: _searchController),
          const Expanded(child: UserListSection()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showDialog(
          context: context,
          builder: (_) => const AddUserDialog(),
        ),
        backgroundColor: AppTheme.materialGreen,
        child: const Icon(Icons.add, color: AppTheme.pureWhite),
      ),
      bottomNavigationBar: const BottomNavSection(),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: layout,
      webChild: Scaffold(
        // Web tidak perlu bottom nav
        appBar: AppBar(
          title: const Text('Manajemen User'),
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: AppTheme.pureWhite,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: () =>
                  ref.read(userManagementProvider.notifier).loadUsers(),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16, left: 8),
              child: ElevatedButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => const AddUserDialog(),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Tambah User'),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            SearchFilterSection(searchController: _searchController),
            const Expanded(child: UserListSection()),
          ],
        ),
      ),
    );
  }
}
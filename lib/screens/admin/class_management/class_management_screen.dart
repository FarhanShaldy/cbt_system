// ══════════════════════════════════════════════════════════════
// FILE   : class_management_screen.dart
// Fungsi : Entry point halaman Manajemen Kelas
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: classManagementProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'class_management_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/search_section.dart';
import 'sections/class_list/class_list_section.dart';
import 'sections/class_list/add_class_dialog.dart';

class ClassManagementScreen extends ConsumerStatefulWidget {
  const ClassManagementScreen({super.key});

  @override
  ConsumerState<ClassManagementScreen> createState() =>
      _ClassManagementScreenState();
}

class _ClassManagementScreenState
    extends ConsumerState<ClassManagementScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (_) => const AddClassDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Kelas'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(classManagementProvider.notifier).loadClasses(),
          ),
        ],
      ),
      body: Column(
        children: [
          SearchSection(searchController: _searchController),
          const Expanded(child: ClassListSection()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: AppTheme.materialGreen,
        child: const Icon(Icons.add, color: AppTheme.pureWhite),
      ),
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Kelas'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(classManagementProvider.notifier).loadClasses(),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16, left: 8),
            child: ElevatedButton.icon(
              onPressed: _showAddDialog,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Kelas'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SearchSection(searchController: _searchController),
          const Expanded(child: ClassListSection()),
        ],
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }
}

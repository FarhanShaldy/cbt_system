// ══════════════════════════════════════════════════════════════
// FILE   : class_detail_screen.dart
// Fungsi : Entry point halaman Detail Kelas
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: classDetailProvider (family — key: classId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'class_detail_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/class_info/class_info_section.dart';
import 'sections/students_section.dart';

class ClassDetailScreen extends ConsumerWidget {
  final String classId;

  const ClassDetailScreen({super.key, required this.classId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(classDetailProvider(classId));

    Widget buildBody() {
      if (state.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          children: [
            ClassInfoSection(classId: classId),
            const SizedBox(height: AppTheme.spacingMd),
            StudentsSection(classId: classId),
            const SizedBox(height: AppTheme.spacingLg),
          ],
        ),
      );
    }

    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kelas'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin/classes'),
          tooltip: 'Kembali',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(classDetailProvider(classId).notifier).loadClassDetails(),
          ),
        ],
      ),
      body: buildBody(),
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kelas'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(classDetailProvider(classId).notifier).loadClassDetails(),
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

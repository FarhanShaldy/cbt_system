// ══════════════════════════════════════════════════════════════
// FILE   : student_course_screen.dart
// Fungsi : Entry point halaman Mata Pelajaran Siswa
//          Hanya berisi Scaffold, AppBar, dan dispatch body
// Provider: studentCourseProvider
// Note   : PopScope tetap ada (blueprint Rule #11 — konsistensi)
//          meski screen read-only dan tidak ada unsaved data
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'student_course_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/course_list_section.dart';

class StudentCourseScreen extends ConsumerStatefulWidget {
  const StudentCourseScreen({super.key});

  @override
  ConsumerState<StudentCourseScreen> createState() =>
      _StudentCourseScreenState();
}

class _StudentCourseScreenState extends ConsumerState<StudentCourseScreen> {
  @override
  Widget build(BuildContext context) {
    final body = RefreshIndicator(
      onRefresh: () => ref.read(studentCourseProvider.notifier).refresh(),
      child: _buildBody(),
    );

    // Mobile: Scaffold + bottom nav
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Mata Pelajaran'),
      ),
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    // Web: tanpa bottom nav (sidebar menangani navigasi)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Mata Pelajaran'),
      ),
      body: body,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: mobileLayout,
        webChild: webLayout,
      ),
    );
  }

  // Dispatch ke state yang sesuai: loading → error → empty → list
  Widget _buildBody() {
    final state = ref.watch(studentCourseProvider);

    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
        ),
      );
    }

    if (state.errorMessage != null) {
      return _buildErrorState(state.errorMessage!);
    }

    if (state.subjects.isEmpty) {
      return _buildEmptyState();
    }

    return const CourseListSection();
  }

  // Blueprint Rule #10: error state tetap sebagai private method di screen
  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () =>
                  ref.read(studentCourseProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #10: empty state tetap sebagai private method di screen
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 64,
              color:
                  Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Belum Ada Mata Pelajaran',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Silakan hubungi administrator',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #11: tetap pakai PopScope + _handleBack() meski screen read-only
  void _handleBack() {
    context.pop();
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : student_results_screen.dart
// Fungsi : Entry point halaman Hasil Ujian Siswa
//          Hanya berisi Scaffold, AppBar, dan dispatch body
// Provider: studentResultsProvider
// Note   : ConsumerStatefulWidget karena TextEditingController (UI state)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'student_results_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/results_list_section.dart';
import 'sections/search_filter/search_filter_section.dart';

class StudentResultsScreen extends ConsumerStatefulWidget {
  const StudentResultsScreen({super.key});

  @override
  ConsumerState<StudentResultsScreen> createState() =>
      _StudentResultsScreenState();
}

class _StudentResultsScreenState extends ConsumerState<StudentResultsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      ref
          .read(studentResultsProvider.notifier)
          .updateSearchQuery(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = RefreshIndicator(
      onRefresh: () => ref.read(studentResultsProvider.notifier).refresh(),
      child: _buildBody(),
    );

    // Mobile: Scaffold + AppBar (back + profile) + bottom nav
    final mobileLayout = Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _handleBack,
          tooltip: 'Kembali',
        ),
        title: const Text('Hasil Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/student/profile'),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    // Web: tanpa back button dan tanpa bottom nav (sidebar menangani navigasi)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/student/profile'),
            tooltip: 'Profile',
          ),
        ],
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

  // Dispatch ke state yang sesuai: loading → error → content
  Widget _buildBody() {
    final state = ref.watch(studentResultsProvider);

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

    return Column(
      children: [
        SearchFilterSection(searchController: _searchController),
        Expanded(
          child: state.results.isEmpty
              ? _buildEmptyState(state)
              : const ResultsListSection(),
        ),
      ],
    );
  }

  // Blueprint Rule #10: error state tetap sebagai private method di screen
  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppTheme.materialRed),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppTheme.materialRed,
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
                  ref.read(studentResultsProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #10: empty state tetap sebagai private method di screen
  // 2 kasus: (1) filter aktif tapi kosong, (2) tidak ada hasil sama sekali
  Widget _buildEmptyState(StudentResultsState state) {
    if (state.isFiltered) {
      String emptyMessage;
      String subMessage;

      if (state.searchQuery.isNotEmpty) {
        emptyMessage = 'Tidak Ada Hasil Untuk "${state.searchQuery}"';
        subMessage = 'Coba ubah kata kunci pencarian atau reset filter';
      } else if (state.selectedSubject != 'Semua') {
        emptyMessage =
            'Tidak Ada Hasil Mata Pelajaran: ${state.selectedSubject}';
        subMessage = 'Anda belum mengerjakan ujian mata pelajaran ini';
      } else {
        emptyMessage = 'Tidak Ada Hasil ${state.selectedExamTypeName}';
        subMessage = 'Anda belum mengerjakan ujian jenis ini';
      }

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.search_off,
                size: 64,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                emptyMessage,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Text(
                subMessage,
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingLg),
              ElevatedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  ref
                      .read(studentResultsProvider.notifier)
                      .updateSubjectFilter('Semua');
                  ref
                      .read(studentResultsProvider.notifier)
                      .updateExamTypeFilter('');
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Reset Filter'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentYellowOrange,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Tidak ada filter aktif dan memang tidak ada hasil
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assessment_outlined,
              size: 64,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Tidak Ada Hasil',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Kerjakan ujian untuk melihat hasil di sini',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.go('/student/exams'),
              icon: const Icon(Icons.quiz_outlined),
              label: const Text('Lihat Ujian'),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #11: tetap pakai PopScope + _handleBack() untuk konsistensi
  void _handleBack() {
    context.go('/student/exams');
  }
}

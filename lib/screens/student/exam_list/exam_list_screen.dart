// ══════════════════════════════════════════════════════════════
// FILE   : exam_list_screen.dart
// Fungsi : Entry point halaman Daftar Ujian Siswa
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: examListProvider
// Note   : ConsumerStatefulWidget karena TextEditingController (UI state)
//          dan RefreshIndicator butuh Future<void> Function() yang akses ref
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exam_list_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/exam_list_section.dart';
import 'sections/search_filter/search_filter_section.dart';

class ExamListScreen extends ConsumerStatefulWidget {
  const ExamListScreen({super.key});

  @override
  ConsumerState<ExamListScreen> createState() => _ExamListScreenState();
}

class _ExamListScreenState extends ConsumerState<ExamListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      ref
          .read(examListProvider.notifier)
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
    final state = ref.watch(examListProvider);

    final body = RefreshIndicator(
      onRefresh: () => ref.read(examListProvider.notifier).refresh(),
      child: _buildBody(context, state),
    );

    final fab = FloatingActionButton(
      onPressed: () => context.go('/student/results'),
      backgroundColor: AppTheme.primaryBlue,
      foregroundColor: AppTheme.pureWhite,
      tooltip: 'Lihat Hasil',
      child: const Icon(Icons.assessment_outlined),
    );

    // Mobile: AppBar dengan tombol refresh + bottom nav
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(examListProvider.notifier).refresh(),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: const BottomNavSection(),
      floatingActionButton: fab,
    );

    // Web: AppBar title only (tanpa refresh button di AppBar), tanpa bottom nav
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
      ),
      body: body,
      floatingActionButton: fab,
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }

  Widget _buildBody(BuildContext context, ExamListState state) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
        ),
      );
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, state.errorMessage!);
    }

    return Column(
      children: [
        SearchFilterSection(searchController: _searchController),
        Expanded(
          child: state.filteredExams.isEmpty
              ? _buildEmptyState(context, state)
              : const ExamListSection(),
        ),
      ],
    );
  }

  // Error state — blueprint rule 10: tetap sebagai private method di screen
  Widget _buildErrorState(BuildContext context, String message) {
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
              onPressed: () => ref.read(examListProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Empty state — blueprint rule 10: tetap sebagai private method di screen
  // 3 kasus: (1) belum ada kelas, (2) filter aktif tapi kosong, (3) tidak ada ujian
  Widget _buildEmptyState(BuildContext context, ExamListState state) {
    // Kasus 1: Siswa belum punya kelas
    if (state.studentClass == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.class_outlined,
                size: 64,
                color:
                    Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                'Belum Ada Kelas',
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
                'Anda belum ditempatkan ke kelas mana pun.\nSilakan hubungi administrator untuk penempatan kelas.',
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // Kasus 2: Filter aktif tapi tidak ada hasil
    final isFiltered = state.searchQuery.isNotEmpty ||
        state.selectedSubject != 'Semua' ||
        state.selectedExamType != 'Semua';

    if (isFiltered) {
      String emptyMessage = 'Tidak Ada Hasil';
      String subMessage = 'Tidak ada ujian yang cocok dengan filter';

      if (state.searchQuery.isNotEmpty) {
        emptyMessage = 'Tidak Ada Ujian Untuk "${state.searchQuery}"';
        subMessage = 'Coba ubah kata kunci pencarian atau ubah filter';
      } else if (state.selectedSubject != 'Semua') {
        emptyMessage = 'Tidak Ada Ujian Mata Pelajaran: ${state.selectedSubject}';
        subMessage = 'Tidak ada ujian yang tersedia untuk mata pelajaran ini';
      } else if (state.selectedExamType != 'Semua') {
        emptyMessage = 'Tidak Ada Ujian Jenis: ${state.selectedExamType}';
        subMessage = 'Tidak ada ujian yang tersedia untuk jenis ujian ini';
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
                color:
                    Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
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
                      .read(examListProvider.notifier)
                      .updateSelectedSubject('Semua');
                  ref
                      .read(examListProvider.notifier)
                      .updateSelectedExamType('Semua');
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

    // Kasus 3: Tidak ada ujian tersedia
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.quiz_outlined,
              size: 64,
              color:
                  Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Tidak Ada Ujian',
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
              'Belum ada ujian yang tersedia saat ini.\nSilakan periksa kembali nanti.',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

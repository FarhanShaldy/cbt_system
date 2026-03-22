// ══════════════════════════════════════════════════════════════
// FILE   : exams_screen.dart
// Fungsi : Entry point halaman Daftar Ujian
//          Hanya berisi Scaffold, AppBar, dan susunan sections
// Provider: examsProvider
// Note   : _searchController dideklarasikan di sini karena UI state,
//          bukan business state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exams_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/exam_list_section.dart';
import 'sections/search_filter/search_filter_section.dart';

class TeacherExamsScreen extends ConsumerStatefulWidget {
  const TeacherExamsScreen({super.key});

  @override
  ConsumerState<TeacherExamsScreen> createState() =>
      _TeacherExamsScreenState();
}

class _TeacherExamsScreenState extends ConsumerState<TeacherExamsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(examsProvider);
    final body = _buildBody(context, state);

    final appBar = AppBar(
      title: const Text('Daftar Ujian'),
    );

    final fab = FloatingActionButton.extended(
      onPressed: () => context.push('/teacher/exams/create'),
      icon: const Icon(Icons.add),
      label: const Text('Buat Ujian'),
      backgroundColor: AppTheme.primaryBlue,
      foregroundColor: AppTheme.pureWhite,
    );

    final mobileLayout = Scaffold(
      appBar: appBar,
      body: body,
      floatingActionButton: fab,
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: appBar,
      body: body,
      floatingActionButton: fab,
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }

  Widget _buildBody(BuildContext context, ExamsState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, state.errorMessage!);
    }

    if (state.filteredExams.isEmpty) {
      return Column(
        children: [
          SearchFilterSection(searchController: _searchController),
          const SizedBox(height: 16),
          Expanded(child: _buildEmptyState(context, state)),
        ],
      );
    }

    return Column(
      children: [
        SearchFilterSection(searchController: _searchController),
        const Expanded(child: ExamListSection()),
      ],
    );
  }

  // Error state dengan tombol retry
  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            'Terjadi Kesalahan',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => ref.read(examsProvider.notifier).refresh(),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  // Empty state: dua sub-case berdasarkan apakah exams kosong atau hanya filter kosong
  Widget _buildEmptyState(BuildContext context, ExamsState state) {
    final isEmpty = state.exams.isEmpty;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isEmpty ? Icons.quiz_outlined : Icons.search_off,
            size: 64,
            color: Theme.of(context)
                .colorScheme
                .onSurface
                .withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            isEmpty ? 'Belum Ada Ujian' : 'Tidak Ada Ujian Ditemukan',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            isEmpty
                ? 'Buat ujian pertama Anda untuk memulai'
                : 'Coba ubah filter atau kata kunci pencarian',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          if (isEmpty) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.push('/teacher/exams/create'),
              icon: const Icon(Icons.add),
              label: const Text('Buat Ujian Baru'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: AppTheme.pureWhite,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

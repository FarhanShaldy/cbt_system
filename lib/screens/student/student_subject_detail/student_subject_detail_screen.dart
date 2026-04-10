// ══════════════════════════════════════════════════════════════
// FILE   : student_subject_detail_screen.dart
// Fungsi : Entry point halaman Detail Mata Pelajaran Siswa.
//          Hanya berisi Scaffold, AppBar, body dispatch, dan
//          background icon overlay.
// Provider: studentSubjectDetailProvider (family, subjectId dari route param)
// Note   : ConsumerStatefulWidget karena butuh widget.subjectId
//          untuk memanggil provider family.
//          PopScope tetap ada (blueprint Rule #11).
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/icon_mapper.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'student_subject_detail_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/exam_list/exam_list_section.dart';

class StudentSubjectDetailScreen extends ConsumerStatefulWidget {
  final String subjectId;

  const StudentSubjectDetailScreen({
    super.key,
    required this.subjectId,
  });

  @override
  ConsumerState<StudentSubjectDetailScreen> createState() =>
      _StudentSubjectDetailScreenState();
}

class _StudentSubjectDetailScreenState
    extends ConsumerState<StudentSubjectDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(studentSubjectDetailProvider(widget.subjectId));

    final body = Stack(
      children: [
        // Background icon overlay (structural UI)
        Positioned.fill(
          child: Center(
            child: Opacity(
              opacity: 0.07,
              child: Icon(
                SubjectIconMapper.getIconFromName(state.subjectIcon),
                size: _getBackgroundIconSize(context),
                color: AppTheme.primaryBlue,
              ),
            ),
          ),
        ),
        // Content (scrollable)
        RefreshIndicator(
          onRefresh: () => ref
              .read(studentSubjectDetailProvider(widget.subjectId).notifier)
              .refresh(),
          child: _buildBody(context, state, ref),
        ),
      ],
    );

    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: Text(state.subjectName),
      ),
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(state.subjectName),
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
  Widget _buildBody(BuildContext context, StudentSubjectDetailState state, WidgetRef ref) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
        ),
      );
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, state.errorMessage!, ref);
    }

    if (state.exams.isEmpty) {
      return _buildEmptyState(context, state.subjectName);
    }

    return ExamListSection(subjectId: widget.subjectId);
  }

  // Blueprint Rule #10: error state tetap sebagai private method di screen
  Widget _buildErrorState(BuildContext context, String message, WidgetRef ref) {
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
              onPressed: () => ref
                  .read(studentSubjectDetailProvider(widget.subjectId).notifier)
                  .refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #10: empty state tetap sebagai private method di screen
  Widget _buildEmptyState(BuildContext context, String subjectName) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.quiz_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Belum Ada Kegiatan',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Tidak Ada kegiatan untuk $subjectName',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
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

  // Hitung ukuran background icon responsif
  // 70% dari dimensi terkecil layar, clamp antara 250–600px
  double _getBackgroundIconSize(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final smaller = size.width < size.height ? size.width : size.height;
    return (smaller * 0.7).clamp(250.0, 600.0);
  }
}

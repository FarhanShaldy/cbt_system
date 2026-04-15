// ══════════════════════════════════════════════════════════════
// FILE   : exam_edit_screen.dart
// Fungsi : Entry point halaman Edit Ujian
//          Scaffold + AppBar + PopScope + Form + susunan sections
// State  : ExamEditState via examEditProvider(examId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exam_edit_notifier.dart';
import 'sections/basic_info_section.dart';
import 'sections/config_section.dart';
import 'sections/schedule_section.dart';
import 'sections/settings_section.dart';
import 'sections/status_indicator_section.dart';
import 'sections/questions/question_section.dart';
import 'sections/file_upload_section.dart';

class TeacherExamEditScreen extends ConsumerStatefulWidget {
  final String examId;
  const TeacherExamEditScreen({super.key, required this.examId});

  @override
  ConsumerState<TeacherExamEditScreen> createState() =>
      _TeacherExamEditScreenState();
}

class _TeacherExamEditScreenState
    extends ConsumerState<TeacherExamEditScreen> {
  final _formKey = GlobalKey<FormState>();

  // Tidak ada TextEditingController di sini.
  // Semua text field dikelola oleh masing-masing section via onChanged.

  Future<void> _handleBack() async {
    final hasUnsaved =
        ref.read(examEditProvider(widget.examId)).hasUnsavedData;
    if (!hasUnsaved) {
      _goBack();
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ada perubahan yang belum disimpan'),
        content: const Text(
            'Keluar sekarang akan membatalkan semua perubahan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Lanjut Edit'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx); // tutup dialog
              _goBack();
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/teacher/exams/${widget.examId}');
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final notifier = ref.read(examEditProvider(widget.examId).notifier);
    final success = await notifier.submit();

    if (success && mounted) {
      context.go('/teacher/exams/${widget.examId}');
    }
    // Jika gagal: tetap di halaman edit — error sudah ditampilkan
    // via notificationProvider di notifier.
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(examEditProvider(widget.examId));
    final bool isSmallScreen = MediaQuery.of(context).size.width < 400;

    final layout = Scaffold(
      appBar: AppBar(
        title: const Text('Edit Ujian'),
        automaticallyImplyLeading: false,
        leading: MediaQuery.of(context).size.width < 768
            ? IconButton(
                onPressed: _handleBack,
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali',
              )
            : null,
        actions: [
          IconButton(
            onPressed: state.isSaving ? null : _handleSubmit,
            icon: state.isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            tooltip: 'Simpan',
          ),
        ],
      ),
      body: _buildBody(state, isSmallScreen),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: layout,
        webChild: layout,
      ),
    );
  }

  Widget _buildBody(ExamEditState state, bool isSmallScreen) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline,
                size: 64, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text('Terjadi Kesalahan',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 8),
            Text(state.errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref
                  .read(examEditProvider(widget.examId).notifier)
                  .loadInitialData(),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(
            isSmallScreen ? 16.0 : AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BasicInfoSection(examId: widget.examId),
            const SizedBox(height: AppTheme.spacingLg),
            ConfigSection(examId: widget.examId),
            const SizedBox(height: AppTheme.spacingLg),
            ScheduleSection(examId: widget.examId),
            const SizedBox(height: AppTheme.spacingLg),
            SettingsSection(examId: widget.examId),
            const SizedBox(height: AppTheme.spacingLg),
            QuestionSection(examId: widget.examId),
            const SizedBox(height: AppTheme.spacingLg),
            FileUploadSection(examId: widget.examId),
            const SizedBox(height: AppTheme.spacingLg),
            StatusIndicatorSection(examId: widget.examId),
          ],
        ),
      ),
    );
  }
}

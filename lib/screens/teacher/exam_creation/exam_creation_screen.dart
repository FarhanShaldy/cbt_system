// ══════════════════════════════════════════════════════════════
// FILE   : exam_creation_screen.dart
// Fungsi : Entry point halaman Buat Ujian Baru
//          Hanya berisi Scaffold, AppBar, Form, dan susunan section
// Provider: examCreationProvider
// Note   : formKey dideklarasikan di sini (infrastruktur UI,
//          bukan business state)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exam_creation_notifier.dart';
import 'sections/basic_info_section.dart';
import 'sections/config_section.dart';
import 'sections/schedule_section.dart';
import 'sections/settings_section.dart';
import 'sections/status_indicator_section.dart';
import 'sections/file_upload_section.dart';
import 'sections/questions/question_section.dart';

class ExamCreationScreen extends ConsumerStatefulWidget {
  const ExamCreationScreen({super.key});

  @override
  ConsumerState<ExamCreationScreen> createState() => _ExamCreationScreenState();
}

class _ExamCreationScreenState extends ConsumerState<ExamCreationScreen> {
  // FormKey di sini karena merupakan infrastruktur UI, bukan business state
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(examCreationProvider);

    final layout = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Buat Ujian Baru'),
          automaticallyImplyLeading: false,
          leading: MediaQuery.of(context).size.width < 768
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _handleBack,
                )
              : null,
          actions: [
            if (!state.isLoading)
              TextButton(
                onPressed: _handleBack,
                child: const Text('Batal'),
              ),
            IconButton(
              icon: state.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              onPressed: state.isLoading ? null : _handleSubmit,
              tooltip: 'Buat Ujian',
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BasicInfoSection(),
                SizedBox(height: 16),
                ConfigSection(),
                SizedBox(height: 16),
                ScheduleSection(),
                SizedBox(height: 16),
                SettingsSection(),
                SizedBox(height: 16),
                QuestionSection(),
                SizedBox(height: 16),
                FileUploadSection(),
                SizedBox(height: 16),
                StatusIndicatorSection(),
                SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: layout,
      webChild: layout,
    );
  }

  // Cek data sebelum kembali — tampilkan konfirmasi jika ada perubahan
  // CATATAN: jangan deklarasikan notifier di sini jika tidak dipakai —
  // akan menghasilkan warning unused_local_variable dari dart analyzer
  void _handleBack() {
    final hasData = ref.read(examCreationProvider).hasUnsavedData;
    if (!hasData) {
      _goBack();
      return;
    }
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar halaman?'),
        content: const Text('Data yang sudah diisi tidak akan tersimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Lanjut Edit'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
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
      context.go('/teacher/exams');
    }
  }

  // Validasi form dulu, lalu serahkan ke Notifier
  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    final success = await ref.read(examCreationProvider.notifier).createExam();
    if (success && mounted) {
      context.go('/teacher/dashboard');
    }
  }
}

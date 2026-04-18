// ══════════════════════════════════════════════════════════════
// FILE   : supervision_screen.dart
// Route  : /teacher/supervision
// Fungsi : Halaman Pengawas — daftar ujian UAS/UTS yang ditugaskan
//          Pengawas ditentukan otomatis saat ujian dibuat (creator)
//          dan bisa disesuaikan oleh admin
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import '../../../widgets/app_sidebar.dart';
import '../../../providers/auth_provider.dart';
import 'supervision_notifier.dart';
import 'sections/supervised_exam_card.dart';
import 'sections/bottom_nav_section.dart';

class SupervisionScreen extends ConsumerWidget {
  const SupervisionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(supervisionProvider);
    final notifier = ref.read(supervisionProvider.notifier);

    final appBar = AppBar(
      title: const Text('Pengawas Ujian'),
      backgroundColor: AppTheme.primaryBlue,
      foregroundColor: AppTheme.pureWhite,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh',
          onPressed: notifier.refresh,
        ),
      ],
    );

    final body = _SupervisionBody(state: state, notifier: notifier);

    final mobile = Scaffold(
      appBar: appBar,
      body: body,
      bottomNavigationBar: const SupervisionBottomNav(),
    );

    final web = Scaffold(
      appBar: appBar,
      body: Row(
        children: [
          const AppSidebar(role: UserRole.teacher),
          Expanded(child: body),
        ],
      ),
    );

    return ResponsiveLayoutWrapper(mobileChild: mobile, webChild: web);
  }
}

// ─── Body ─────────────────────────────────────────────────────

class _SupervisionBody extends StatelessWidget {
  final SupervisionState state;
  final SupervisionNotifier notifier;

  const _SupervisionBody({required this.state, required this.notifier});

  @override
  Widget build(BuildContext context) {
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
                      color: Theme.of(context).colorScheme.error,
                    )),
            const SizedBox(height: 8),
            Text(state.errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: notifier.refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (state.supervisedExams.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.visibility_off_outlined,
                size: 64,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text(
              'Belum ada ujian yang diawasi',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Kamu akan otomatis menjadi pengawas\nsaat membuat ujian bertipe UAS atau UTS.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Info banner ────────────────────────────────────
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(AppTheme.spacingMd),
          padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingMd, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(
                color: AppTheme.primaryBlue.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline,
                  size: 16, color: AppTheme.primaryBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kamu ditugaskan sebagai pengawas untuk ${state.supervisedExams.length} ujian UAS/UTS. '
                  'Tekan "Monitor Ujian" saat ujian sedang berlangsung.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.primaryBlue,
                      ),
                ),
              ),
            ],
          ),
        ),

        // ── List ──────────────────────────────────────────
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(
                AppTheme.spacingMd, 0, AppTheme.spacingMd, AppTheme.spacingMd),
            itemCount: state.supervisedExams.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.spacingMd),
              child: SupervisedExamCard(exam: state.supervisedExams[i]),
            ),
          ),
        ),
      ],
    );
  }
}

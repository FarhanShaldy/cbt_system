// ══════════════════════════════════════════════════════════════
// FILE   : supervisors_section.dart
// SECTION: Daftar Pengawas Ujian (hanya untuk UAS/UTS)
// Fungsi : Admin bisa lihat, tambah, dan hapus pengawas ujian
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../theme/app_theme.dart';
import '../../../../services/teacher/teacher_supervision_service.dart';
import '../../../../providers/notification_provider.dart';
import '../exam_detail_notifier.dart';

// ─── Local provider for supervisor list ──────────────────────

final _supervisorListProvider = StateNotifierProvider.autoDispose
    .family<_SupervisorListNotifier, _SupervisorListState, String>(
  (ref, examId) => _SupervisorListNotifier(ref, examId),
);

class _SupervisorListState {
  final List<Map<String, dynamic>> supervisors;
  final bool isLoading;
  final bool isActionLoading;

  const _SupervisorListState({
    this.supervisors = const [],
    this.isLoading = false,
    this.isActionLoading = false,
  });

  _SupervisorListState copyWith({
    List<Map<String, dynamic>>? supervisors,
    bool? isLoading,
    bool? isActionLoading,
  }) {
    return _SupervisorListState(
      supervisors: supervisors ?? this.supervisors,
      isLoading: isLoading ?? this.isLoading,
      isActionLoading: isActionLoading ?? this.isActionLoading,
    );
  }
}

class _SupervisorListNotifier extends StateNotifier<_SupervisorListState> {
  final Ref _ref;
  final String _examId;

  _SupervisorListNotifier(this._ref, this._examId)
      : super(const _SupervisorListState()) {
    loadSupervisors();
  }

  Future<void> loadSupervisors() async {
    state = state.copyWith(isLoading: true);
    try {
      final supervisors =
          await TeacherSupervisionService.getSupervisorsForExam(_examId);
      if (!mounted) return;
      state = state.copyWith(supervisors: supervisors, isLoading: false);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> removeSupervisor(String supervisorId, String name) async {
    state = state.copyWith(isActionLoading: true);
    try {
      await TeacherSupervisionService.removeSupervisorById(supervisorId);
      _ref
          .read(notificationProvider.notifier)
          .showSuccess('Pengawas $name berhasil dihapus');
      await loadSupervisors();
    } catch (e) {
      _ref
          .read(notificationProvider.notifier)
          .showError('Gagal menghapus pengawas: $e');
      if (!mounted) return;
      state = state.copyWith(isActionLoading: false);
    }
  }

  Future<void> addSupervisor(String teacherId, String name) async {
    state = state.copyWith(isActionLoading: true);
    try {
      await TeacherSupervisionService.addSupervisor(
          examId: _examId, teacherId: teacherId);
      _ref
          .read(notificationProvider.notifier)
          .showSuccess('$name berhasil ditambahkan sebagai pengawas');
      await loadSupervisors();
    } catch (e) {
      _ref
          .read(notificationProvider.notifier)
          .showError('Gagal menambahkan pengawas: $e');
      if (!mounted) return;
      state = state.copyWith(isActionLoading: false);
    }
  }
}

// ─── Widget ───────────────────────────────────────────────────

class SupervisorsSection extends ConsumerWidget {
  final String examId;
  const SupervisorsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final examState = ref.watch(adminExamDetailProvider(examId));
    final typeName =
        (examState.exam?['exam_types']?['name'] as String? ?? '').toUpperCase();

    // Hanya tampilkan untuk UAS/UTS
    if (typeName != 'UAS' && typeName != 'UTS') return const SizedBox.shrink();

    final state = ref.watch(_supervisorListProvider(examId));
    final notifier = ref.read(_supervisorListProvider(examId).notifier);

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────────────
            Row(
              children: [
                Icon(Icons.supervisor_account_outlined,
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pengawas Ujian (${state.supervisors.length})',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                // Badge tipe ujian
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.materialOrange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    typeName,
                    style: const TextStyle(
                      color: AppTheme.materialOrange,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: state.isActionLoading
                      ? null
                      : () => _showAddSupervisorDialog(context, ref, notifier),
                  icon: const Icon(Icons.person_add_outlined, size: 16),
                  label: const Text('Tambah'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryBlue,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingMd),

            // ── List ──────────────────────────────────────────
            if (state.isLoading)
              const Center(
                  child: Padding(
                padding: EdgeInsets.all(AppTheme.spacingLg),
                child: CircularProgressIndicator(),
              ))
            else if (state.supervisors.isEmpty)
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: AppTheme.spacingLg),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.supervisor_account_outlined,
                          size: 36,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.3)),
                      const SizedBox(height: 8),
                      Text(
                        'Belum ada pengawas terdaftar.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Admin dapat menambahkan pengawas dengan tombol "Tambah" di atas.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...state.supervisors.map((supervisor) {
                final userData =
                    supervisor['users'] as Map<String, dynamic>?;
                final name = userData?['full_name'] as String? ?? '-';
                final email = userData?['email'] as String? ?? '-';
                final recordId = supervisor['id'] as String;
                final assignedAt = supervisor['assigned_at'] as String?;

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surface
                        .withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .outline
                          .withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor:
                            AppTheme.primaryBlue.withValues(alpha: 0.15),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600)),
                            Text(email,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant)),
                            if (assignedAt != null)
                              Text(
                                _formatDate(assignedAt),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                        fontSize: 11),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: state.isActionLoading
                            ? null
                            : () => _confirmRemove(
                                  context,
                                  notifier,
                                  recordId,
                                  name,
                                ),
                        icon: const Icon(Icons.remove_circle_outline,
                            color: AppTheme.materialRed, size: 20),
                        tooltip: 'Hapus Pengawas',
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr);
      return 'Ditugaskan: ${dt.day.toString().padLeft(2, '0')}/'
          '${dt.month.toString().padLeft(2, '0')}/'
          '${dt.year}';
    } catch (_) {
      return '';
    }
  }

  Future<void> _confirmRemove(
    BuildContext context,
    _SupervisorListNotifier notifier,
    String recordId,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pengawas?'),
        content: Text('Hapus $name dari daftar pengawas ujian ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.materialRed),
            child: const Text('Hapus',
                style: TextStyle(color: AppTheme.pureWhite)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      notifier.removeSupervisor(recordId, name);
    }
  }

  Future<void> _showAddSupervisorDialog(
    BuildContext context,
    WidgetRef ref,
    _SupervisorListNotifier notifier,
  ) async {
    // Ambil daftar guru dari Supabase
    List<Map<String, dynamic>> teachers = [];
    try {
      final response = await Supabase.instance.client
          .from('users')
          .select('id, full_name, email')
          .eq('role', 'Teacher')
          .order('full_name', ascending: true);
      teachers = List<Map<String, dynamic>>.from(response);
    } catch (_) {
      teachers = [];
    }

    if (!context.mounted) return;

    String? selectedTeacherId;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Tambah Pengawas'),
          content: SizedBox(
            width: 320,
            child: teachers.isEmpty
                ? const Text('Tidak ada guru tersedia.')
                : DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Pilih Guru',
                      border: OutlineInputBorder(),
                    ),
                    initialValue: selectedTeacherId,
                    items: teachers
                        .map((t) => DropdownMenuItem<String>(
                              value: t['id'] as String,
                              child: Text(
                                t['full_name'] as String? ?? '-',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => selectedTeacherId = v),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: selectedTeacherId == null
                  ? null
                  : () {
                      final teacher = teachers.firstWhere(
                          (t) => t['id'] == selectedTeacherId);
                      Navigator.pop(ctx);
                      notifier.addSupervisor(
                        selectedTeacherId!,
                        teacher['full_name'] as String? ?? '-',
                      );
                    },
              child: const Text('Tambahkan'),
            ),
          ],
        ),
      ),
    );
  }
}

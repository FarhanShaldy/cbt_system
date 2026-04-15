// ══════════════════════════════════════════════════════════════
// FILE   : role_specific_section.dart
// SECTION: Role Specific Info
// Fungsi : Menampilkan informasi spesifik berdasarkan role user
//          Student → data siswa + kelas
//          Teacher → info guru
// State  : UserDetailState via userDetailProvider
// Methods: createStudentProfile(), updateStudent()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../user_detail_notifier.dart';
import 'user_info/create_student_profile_dialog.dart';
import 'user_info/edit_student_dialog.dart';

class RoleSpecificSection extends ConsumerWidget {
  final String userId;

  const RoleSpecificSection({super.key, required this.userId});

  Widget _buildInfoCard(
    BuildContext context,
    String title,
    List<Widget> children, {
    Widget? action,
  }) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
                if (action != null) action,
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value.isEmpty || value.toLowerCase() == 'null' ? 'NULL' : value,
              style: TextStyle(
                color: value.isEmpty || value.toLowerCase() == 'null'
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : Theme.of(context).colorScheme.onSurface,
                fontStyle: value.isEmpty || value.toLowerCase() == 'null'
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null ||
        dateString.isEmpty ||
        dateString.toLowerCase() == 'null') {
      return 'NULL';
    }
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'Invalid Date';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(userDetailProvider(userId));
    final userRole = state.userData?['role']?.toString();

    if (state.studentData == null) {
      if (userRole == 'Student') {
        return _buildInfoCard(
          context,
          'Informasi Siswa',
          [const Text('Data siswa tidak ditemukan')],
          action: ElevatedButton.icon(
            onPressed: () => showDialog(
              context: context,
              builder: (_) =>
                  CreateStudentProfileDialog(userId: userId),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Buat Profil Siswa'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.materialGreen,
              foregroundColor: AppTheme.pureWhite,
            ),
          ),
        );
      } else if (userRole == 'Teacher') {
        return _buildInfoCard(
          context,
          'Informasi Guru',
          [const Text('Belum ada kelas yang diampu')],
        );
      }
      return const SizedBox.shrink();
    }

    if (userRole == 'Student') {
      return _buildInfoCard(
        context,
        'Informasi Siswa',
        [
          _buildInfoRow(context, 'Student ID',
              state.studentData!['id']?.toString() ?? 'NULL'),
          _buildInfoRow(context, 'Nomor Induk',
              state.studentData!['student_number']?.toString() ?? 'NULL'),
          _buildInfoRow(
              context,
              'Nama Kelas',
              state.studentData!['classes']?['name']?.toString() ??
                  'NULL'),
          _buildInfoRow(
              context,
              'Deskripsi Kelas',
              state.studentData!['classes']?['description']?.toString() ??
                  'NULL'),
          _buildInfoRow(
              context,
              'Tingkat Kelas',
              state.studentData!['classes']?['grade_level']?.toString() ??
                  'NULL'),
          _buildInfoRow(context, 'Didaftarkan',
              _formatDate(state.studentData!['enrolled_at']?.toString())),
        ],
        action: ElevatedButton.icon(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => EditStudentDialog(
              userId: userId,
              studentData: state.studentData!,
            ),
          ),
          icon: const Icon(Icons.school),
          label: const Text('Edit Profil Siswa'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.materialGreen,
            foregroundColor: AppTheme.pureWhite,
          ),
        ),
      );
    }

    if (userRole == 'Teacher') {
      final classCount =
          state.studentData!['teaching_classes_count'] as int? ?? 0;
      final info = state.studentData!['info'] as String?;

      return _buildInfoCard(
        context,
        'Informasi Guru',
        [
          _buildInfoRow(context, 'Status', 'Guru'),
          _buildInfoRow(
              context, 'Jumlah Kelas Diampu', classCount.toString()),
          if (info != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      info,
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.primary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(
            '📚 Fitur penugasan kelas akan tersedia di versi mendatang',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }
}

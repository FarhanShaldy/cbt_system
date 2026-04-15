// ══════════════════════════════════════════════════════════════
// FILE   : students_section.dart
// SECTION: Daftar Siswa
// Fungsi : Menampilkan daftar siswa di kelas ini
// State  : ClassDetailState via classDetailProvider(classId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../class_detail_notifier.dart';

class StudentsSection extends ConsumerWidget {
  final String classId;

  const StudentsSection({super.key, required this.classId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(classDetailProvider(classId)).students;

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daftar Siswa (${students.length})',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            if (students.isEmpty)
              const Text('Belum ada siswa di kelas ini.')
            else
              Column(
                children: students.map((student) {
                  final avatarLabel = student['student_number']
                          ?.toString()
                          .substring(0, 2)
                          .toUpperCase() ??
                      'S';
                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 8),
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.primaryBlue,
                        child: Text(
                          avatarLabel,
                          style: const TextStyle(
                            color: AppTheme.pureWhite,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        student['users']?['full_name']?.toString() ?? 'NULL',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              'NIS: ${student['student_number']?.toString() ?? 'NULL'}'),
                          Text(
                              'Email: ${student['users']?['email']?.toString() ?? 'NULL'}'),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.arrow_forward_ios),
                        onPressed: () {
                          final userId = student['users']?['id'];
                          if (userId != null) {
                            context.go('/admin/user-detail/$userId');
                          }
                        },
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : config_section.dart
// SECTION: Konfigurasi Ujian
// Fungsi : Dropdown mapel, kelas, jenis ujian, tipe ujian, durasi, status
// State  : ExamEditState via adminExamEditProvider(examId)
// Methods: updateSubject(), updateClass(), updateExamType(),
//          updateExamTypeId(), updateStatus(), updateDuration()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_edit_notifier.dart';

class ConfigSection extends ConsumerWidget {
  final String examId;
  const ConfigSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamEditProvider(examId));
    final notifier = ref.read(adminExamEditProvider(examId).notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Konfigurasi Ujian',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),

            // Mata Pelajaran
            DropdownButtonFormField<String>(
              initialValue: state.selectedSubjectId,
              decoration: const InputDecoration(
                  labelText: 'Mata Pelajaran', border: OutlineInputBorder()),
              items: state.subjects
                  .map((s) => DropdownMenuItem<String>(
                        value: s['id'] as String,
                        child: Text(s['name'] as String,
                            overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) notifier.updateSubject(v);
              },
              validator: (v) => v == null ? 'Pilih mata pelajaran' : null,
            ),
            const SizedBox(height: 12),

            // Kelas
            DropdownButtonFormField<String>(
              initialValue: state.selectedClassId,
              decoration: const InputDecoration(
                  labelText: 'Kelas', border: OutlineInputBorder()),
              items: state.classes
                  .map((c) => DropdownMenuItem<String>(
                        value: c['id'] as String,
                        child: Text(
                            '${c['name']} (Kelas ${c['grade_level']})',
                            overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) notifier.updateClass(v);
              },
              validator: (v) => v == null ? 'Pilih kelas' : null,
            ),
            const SizedBox(height: 12),

            // Jenis Ujian (format soal)
            DropdownButtonFormField<String>(
              initialValue: state.examType,
              decoration: const InputDecoration(
                  labelText: 'Jenis Ujian', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(
                    value: 'multiple_choice', child: Text('Pilihan Ganda')),
                DropdownMenuItem(value: 'essay', child: Text('Essay')),
                DropdownMenuItem(
                    value: 'campuran',
                    child: Text('Campuran (MC + Essay)')),
              ],
              onChanged: (v) {
                if (v != null) notifier.updateExamType(v);
              },
            ),
            const SizedBox(height: 12),

            // Tipe Ujian (UTS, UAS, dll dari DB)
            DropdownButtonFormField<String>(
              initialValue: state.selectedExamTypeId,
              decoration: const InputDecoration(
                  labelText: 'Tipe Ujian', border: OutlineInputBorder()),
              items: state.examTypes
                  .map((t) => DropdownMenuItem<String>(
                        value: t['id'] as String,
                        child: Text(
                            '${t['name']} (${t['duration_minutes']} menit)',
                            overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) notifier.updateExamTypeId(v);
              },
              validator: (v) => v == null ? 'Pilih tipe ujian' : null,
            ),
            const SizedBox(height: 12),

            // Durasi — key berubah saat durasi auto-update agar initialValue terupdate
            TextFormField(
              key: ValueKey('duration_${state.duration}'),
              initialValue: state.duration.toString(),
              decoration: const InputDecoration(
                labelText: 'Durasi (menit)',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.timer),
              ),
              keyboardType: TextInputType.number,
              onChanged: (v) {
                final parsed = int.tryParse(v);
                if (parsed != null) notifier.updateDuration(parsed);
              },
              validator: (v) {
                final d = int.tryParse(v ?? '');
                if (d == null || d <= 0) return 'Durasi harus lebih dari 0';
                return null;
              },
            ),
            const SizedBox(height: 12),

            // Status Ujian
            DropdownButtonFormField<String>(
              initialValue: state.selectedStatus,
              decoration: const InputDecoration(
                  labelText: 'Status Ujian', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'Draft', child: Text('Draft')),
                DropdownMenuItem(
                    value: 'Scheduled', child: Text('Terjadwal')),
                DropdownMenuItem(value: 'Active', child: Text('Aktif')),
                DropdownMenuItem(
                    value: 'Inactive', child: Text('Tidak Aktif')),
              ],
              onChanged: (v) {
                if (v != null) notifier.updateStatus(v);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : config_section.dart
// SECTION: Konfigurasi Ujian
// Fungsi : Dropdown mata pelajaran, kelas, jenis ujian,
//          tipe ujian, durasi, dan status ujian
// State  : ExamCreationState via examCreationProvider
// Methods: selectSubject(), selectClass(), selectExamType(),
//          selectStatus(), selectExamFormat(), updateDuration()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_creation_notifier.dart';

class ConfigSection extends ConsumerWidget {
  const ConfigSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examCreationProvider);
    final notifier = ref.read(examCreationProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Konfigurasi Ujian',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),

            // Warning: belum ada mata pelajaran yang ditugaskan
            if (state.subjects.isEmpty && !state.isLoading)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: Theme.of(context).colorScheme.onErrorContainer),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Anda belum ditugaskan ke mata pelajaran apapun. Hubungi admin.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Mata Pelajaran
            DropdownButtonFormField<String>(
              initialValue: state.selectedSubjectId,
              decoration: const InputDecoration(
                labelText: 'Mata Pelajaran',
                border: OutlineInputBorder(),
              ),
              items: state.subjects.map((s) => DropdownMenuItem<String>(
                value: s['id'] as String,
                child: Text(s['name'] as String,
                    overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: (v) { if (v != null) notifier.selectSubject(v); },
              validator: (v) => v == null ? 'Pilih mata pelajaran' : null,
            ),
            const SizedBox(height: 12),

            // Kelas — cascading: hanya aktif setelah subject dipilih
            DropdownButtonFormField<String>(
              initialValue: state.selectedClassId,
              decoration: InputDecoration(
                labelText: 'Kelas',
                border: const OutlineInputBorder(),
                hintText: state.selectedSubjectId == null
                    ? 'Pilih mata pelajaran dulu'
                    : state.filteredClasses.isEmpty
                        ? 'Tidak ada kelas tersedia'
                        : null,
              ),
              items: state.filteredClasses.map((c) => DropdownMenuItem<String>(
                value: (c['id'] as String?) ?? '',
                child: Text('${(c['grade_level'] as Object?) ?? ''} ${(c['name'] as String?) ?? ''}',
                    overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: state.selectedSubjectId == null
                  ? null // disabled until subject is selected
                  : (v) { if (v != null) notifier.selectClass(v); },
              validator: (v) => v == null || v.isEmpty ? 'Pilih kelas' : null,
            ),
            const SizedBox(height: 12),

            // Jenis Ujian (format soal)
            DropdownButtonFormField<String>(
              initialValue: state.examType,
              decoration: const InputDecoration(
                labelText: 'Jenis Ujian',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'multiple_choice', child: Text('Pilihan Ganda')),
                DropdownMenuItem(value: 'essay', child: Text('Essay')),
                DropdownMenuItem(value: 'campuran', child: Text('Campuran (MC + Essay)')),
              ],
              onChanged: (v) { if (v != null) notifier.selectExamFormat(v); },
            ),
            const SizedBox(height: 12),

            // Tipe Ujian (UTS, UAS, dll dari DB)
            DropdownButtonFormField<String>(
              initialValue: state.selectedExamTypeId,
              decoration: const InputDecoration(
                labelText: 'Tipe Ujian',
                border: OutlineInputBorder(),
              ),
              items: state.examTypes.map((t) => DropdownMenuItem<String>(
                value: t['id'] as String,
                child: Text('${t['name']} (${t['duration_minutes']} menit)',
                    overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: (v) { if (v != null) notifier.selectExamType(v); },
              validator: (v) => v == null ? 'Pilih tipe ujian' : null,
            ),
            const SizedBox(height: 12),

            // Durasi
            TextFormField(
              initialValue: state.durationMinutes.toString(),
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

            // Status
            DropdownButtonFormField<String>(
              initialValue: state.selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Status Ujian',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Draft', child: Text('Draft')),
                DropdownMenuItem(value: 'Scheduled', child: Text('Terjadwal')),
                DropdownMenuItem(value: 'Active', child: Text('Aktif')),
                DropdownMenuItem(value: 'Inactive', child: Text('Tidak Aktif')),
              ],
              onChanged: (v) { if (v != null) notifier.selectStatus(v); },
            ),
          ],
        ),
      ),
    );
  }
}

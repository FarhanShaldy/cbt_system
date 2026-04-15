// ══════════════════════════════════════════════════════════════
// FILE   : schedule_section.dart
// SECTION: Jadwal Ujian
// Fungsi : Date/time picker waktu mulai & selesai (WIB ↔ UTC)
//          Picker tampil WIB, state simpan UTC
// State  : ExamEditState via adminExamEditProvider(examId)
// Methods: updateStartTime(), updateEndTime(), toWib()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../exam_edit_notifier.dart';

class ScheduleSection extends ConsumerWidget {
  final String examId;
  const ScheduleSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamEditProvider(examId));
    final notifier = ref.read(adminExamEditProvider(examId).notifier);

    final fmt = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');

    // Tampilkan WIB; fallback ke now jika null
    final startWib = state.startTime != null
        ? notifier.toWib(state.startTime!)
        : DateTime.now();
    final endWib = state.endTime != null
        ? notifier.toWib(state.endTime!)
        : DateTime.now().add(const Duration(hours: 1));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Jadwal Ujian',
                style: Theme.of(context).textTheme.headlineSmall),
            ListTile(
              title: const Text('Waktu Mulai'),
              subtitle: Text(state.startTime != null
                  ? '${fmt.format(startWib)} WIB'
                  : 'Pilih waktu'),
              trailing: TextButton(
                onPressed: () => _pickDateTime(context, startWib,
                    notifier.updateStartTime),
                child: const Text('Pilih'),
              ),
            ),
            ListTile(
              title: const Text('Waktu Selesai'),
              subtitle: Text(state.endTime != null
                  ? '${fmt.format(endWib)} WIB'
                  : 'Pilih waktu'),
              trailing: TextButton(
                onPressed: () => _pickDateTime(context, endWib,
                    notifier.updateEndTime),
                child: const Text('Pilih'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDateTime(
    BuildContext context,
    DateTime initialWib,
    void Function(DateTime) onSelected,
  ) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initialWib,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialWib),
    );
    if (time == null) return;

    onSelected(DateTime(
        date.year, date.month, date.day, time.hour, time.minute));
  }
}

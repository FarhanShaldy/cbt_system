// ══════════════════════════════════════════════════════════════
// FILE   : schedule_section.dart
// SECTION: Jadwal Ujian
// Fungsi : Date/time picker untuk waktu mulai dan selesai
//          Picker menampilkan WIB, state menyimpan UTC
// State  : ExamCreationState via examCreationProvider
// Methods: updateStartTime(), updateEndTime(), toWib()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../exam_creation_notifier.dart';

class ScheduleSection extends ConsumerWidget {
  const ScheduleSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examCreationProvider);
    final notifier = ref.read(examCreationProvider.notifier);

    // Tampilkan dalam WIB (UTC+7)
    final startWib = notifier.toWib(state.startTime);
    final endWib = notifier.toWib(state.endTime);
    final fmt = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');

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
              subtitle: Text(fmt.format(startWib)),
              trailing: TextButton(
                onPressed: () => _pickDateTime(context, startWib,
                    (dt) => notifier.updateStartTime(dt)),
                child: const Text('Pilih'),
              ),
            ),
            ListTile(
              title: const Text('Waktu Selesai'),
              subtitle: Text(fmt.format(endWib)),
              trailing: TextButton(
                onPressed: () => _pickDateTime(context, endWib,
                    (dt) => notifier.updateEndTime(dt)),
                child: const Text('Pilih'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tampilkan date picker lalu time picker secara berurutan
  // DateTime yang dikembalikan adalah WIB — konversi ke UTC dilakukan di Notifier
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

    onSelected(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }
}

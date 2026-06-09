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
    final startWib = state.startTime.toWib();
    final endWib = state.endTime.toWib();
    final fmt = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');

    // Validasi internal untuk tampilan UI jika terjadi ketidakselarasan waktu
    final isTimeInvalid = !state.endTime.isAfter(state.startTime);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Jadwal Ujian',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.play_circle_outline, color: Colors.green),
              title: const Text('Waktu Mulai', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(fmt.format(startWib)),
              trailing: TextButton(
                onPressed: () => _pickDateTime(context, startWib,
                    (dt) => notifier.updateStartTime(dt)),
                child: const Text('Pilih'),
              ),
            ),
            Divider(color: Colors.grey.shade300),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.stop_circle_outlined, 
                color: isTimeInvalid ? Colors.red : Colors.orange,
              ),
              title: const Text('Waktu Selesai', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                fmt.format(endWib),
                style: TextStyle(
                  color: isTimeInvalid ? Colors.red : null,
                  fontWeight: isTimeInvalid ? FontWeight.bold : null,
                ),
              ),
              trailing: TextButton(
                onPressed: () => _pickDateTime(context, endWib,
                    (dt) => notifier.updateEndTime(dt)),
                child: const Text('Pilih'),
              ),
            ),
            if (isTimeInvalid) ...[
              const SizedBox(height: 8),
              Row(
                children: const [
                  Icon(Icons.error_outline, color: Colors.red, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'Waktu selesai harus setelah waktu mulai',
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ],
              ),
            ],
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
      firstDate: DateTime.now().subtract(const Duration(days: 30)), // Rentang mundur diperlonggar agar fleksibel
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
extension DateTimeWibExt on DateTime {
  // Konversi dari UTC (State) ke WIB untuk Tampilan UI
  DateTime toWib() => add(const Duration(hours: 7));
  
  // Konversi dari WIB (Picker) ke UTC untuk disimpan ke State
  DateTime toUtcFromWib() => subtract(const Duration(hours: 7));
}
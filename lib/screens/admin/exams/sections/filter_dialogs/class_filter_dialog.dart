import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exams_notifier.dart';

class ClassFilterDialog extends ConsumerWidget {
  const ClassFilterDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamsProvider);
    final notifier = ref.read(adminExamsProvider.notifier);

    return AlertDialog(
      title: const Text('Pilih Kelas'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('Semua'),
              trailing: state.selectedClass == 'Semua'
                  ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                  : null,
              onTap: () {
                notifier.updateClassFilter('Semua');
                Navigator.pop(context);
              },
            ),
            ...state.classes.map((cls) => ListTile(
                  title: Text(cls['name'] ?? 'No Name'),
                  trailing: state.selectedClass == cls['name']
                      ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () {
                    notifier.updateClassFilter(cls['name'] ?? 'Semua');
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    );
  }
}

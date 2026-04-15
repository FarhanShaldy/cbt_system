import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exams_notifier.dart';

class StatusFilterDialog extends ConsumerWidget {
  const StatusFilterDialog({super.key});

  static const _statuses = ['Semua', 'Active', 'Inactive', 'Draft'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamsProvider);
    final notifier = ref.read(adminExamsProvider.notifier);

    return AlertDialog(
      title: const Text('Pilih Status'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: _statuses
              .map((status) => ListTile(
                    title: Text(status),
                    trailing: state.selectedStatus == status
                        ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                        : null,
                    onTap: () {
                      notifier.updateStatusFilter(status);
                      Navigator.pop(context);
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }
}

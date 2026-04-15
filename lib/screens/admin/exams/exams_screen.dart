import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exams_notifier.dart';
import 'sections/search_filter_section.dart';
import 'sections/exam_list_section.dart';
import 'sections/bottom_nav_section.dart';

class AdminExamsScreen extends ConsumerWidget {
  const AdminExamsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appBar = AppBar(
      title: const Text(
        'Manajemen Ujian',
        style: TextStyle(
          color: AppTheme.pureWhite,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: AppTheme.primaryBlue,
      elevation: 0,
      iconTheme: const IconThemeData(color: AppTheme.pureWhite),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: AppTheme.pureWhite),
          onPressed: () => ref.read(adminExamsProvider.notifier).loadData(),
          tooltip: 'Refresh',
        ),
      ],
    );

    const body = Column(
      children: [
        SearchFilterSection(),
        Expanded(child: ExamListSection()),
      ],
    );

    final mobileLayout = Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: appBar,
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: appBar,
      body: body,
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }
}

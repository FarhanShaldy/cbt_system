import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import '../../providers/notification_provider.dart';

class QuestionBankScreen extends ConsumerWidget {
  const QuestionBankScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Layout is same for mobile and web (no bottom navigation)
    final layout = Scaffold(
      appBar: AppBar(
        title: const Text('Bank Soal'),
        leading: MediaQuery.of(context).size.width < 768
            ? IconButton(
                onPressed: () => context.go('/teacher/dashboard'),
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali',
              )
            : null,
        actions: [
          if (MediaQuery.of(context).size.width < 768)
            IconButton(
              onPressed: () {
                ref.read(notificationProvider.notifier).showInfo('Data sudah diperbarui');
              },
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          // Future implementation untuk load question bank data
          await Future.delayed(const Duration(seconds: 1));
          if (context.mounted) {
            ref.read(notificationProvider.notifier).showInfo('Bank Soal diperbarui');
          }
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.quiz_outlined,
                        size: 64,
                        color: AppTheme.navyDarkGray,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Bank Soal',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.navyDarkGray,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Akan segera tersedia\nTarik ke bawah untuk refresh',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.navyDarkGray,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: layout,
      webChild: layout,
    );
  }
}
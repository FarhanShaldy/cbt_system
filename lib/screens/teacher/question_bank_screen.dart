import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class QuestionBankScreen extends StatelessWidget {
  const QuestionBankScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Data sudah diperbarui'),
                    backgroundColor: AppTheme.primaryBlue,
                  ),
                );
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
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Bank Soal diperbarui'),
                backgroundColor: AppTheme.primaryBlue,
              ),
            );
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
// Placeholder screens for teacher navigation
// These would be implemented with full functionality in a real app

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';

class TeacherExamsScreen extends StatelessWidget {
  const TeacherExamsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
        actions: [
          IconButton(
            onPressed: () => context.go('/teacher/exams/create'),
            icon: const Icon(Icons.add),
            tooltip: 'Buat Ujian Baru',
          ),
        ],
      ),
      body: const Center(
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
              'Daftar Ujian Guru',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: AppTheme.navyDarkGray,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Akan segera tersedia',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: AppTheme.navyDarkGray,
              ),
            ),
            SizedBox(height: 24),
            Text(
              'Gunakan tombol + untuk membuat ujian baru',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.navyDarkGray,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/teacher/exams/create'),
        icon: const Icon(Icons.add),
        label: const Text('Buat Ujian'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
      ),
      bottomNavigationBar: _buildBottomNavigationBar(context),
    );
  }

  Widget _buildBottomNavigationBar(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: 1, // Exams tab
      onTap: (index) {
        _handleNavigation(index, context);
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.quiz_outlined),
          label: 'Ujian',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.assessment_outlined),
          label: 'Hasil',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }

  void _handleNavigation(int index, BuildContext context) {
    switch (index) {
      case 0: // Dashboard
        context.go('/teacher/dashboard');
        break;
      case 1: // Exams
        // Already on this page
        break;
      case 2: // Results
        context.go('/teacher/results');
        break;
      case 3: // Profile
        context.go('/teacher/profile');
        break;
    }
  }
}

class ExamMonitorScreen extends StatelessWidget {
  final String examId;

  const ExamMonitorScreen({super.key, required this.examId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitoring Ujian'),
      ),
      body: Center(
        child: Text(
          'Monitoring Ujian ID: $examId\n(Akan segera tersedia)',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}

class QuestionBankScreen extends StatelessWidget {
  const QuestionBankScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bank Soal'),
      ),
      body: const Center(
        child: Text(
          'Bank Soal\n(Akan segera tersedia)',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Ujian'),
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assessment_outlined,
              size: 64,
              color: AppTheme.navyDarkGray,
            ),
            SizedBox(height: 16),
            Text(
              'Hasil Ujian Guru',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: AppTheme.navyDarkGray,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Akan segera tersedia',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: AppTheme.navyDarkGray,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(context),
    );
  }

  Widget _buildBottomNavigationBar(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: 2, // Results tab
      onTap: (index) {
        _handleNavigation(index, context);
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.quiz_outlined),
          label: 'Ujian',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.assessment_outlined),
          label: 'Hasil',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }

  void _handleNavigation(int index, BuildContext context) {
    switch (index) {
      case 0: // Dashboard
        context.go('/teacher/dashboard');
        break;
      case 1: // Exams
        context.go('/teacher/exams');
        break;
      case 2: // Results
        // Already on this page
        break;
      case 3: // Profile
        context.go('/teacher/profile');
        break;
    }
  }
}
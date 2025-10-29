// Placeholder screens for teacher navigation
// These would be implemented with full functionality in a real app

import 'package:flutter/material.dart';

class TeacherExamsScreen extends StatelessWidget {
  const TeacherExamsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
      ),
      body: const Center(
        child: Text(
          'Daftar Ujian Guru\n(Akan segera tersedia)',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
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
        child: Text(
          'Hasil Ujian Guru\n(Akan segera tersedia)',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
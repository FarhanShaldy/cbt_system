import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class QuestionBankScreen extends StatelessWidget {
  const QuestionBankScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bank Soal'),
        leading: IconButton(
          onPressed: () => context.go('/teacher/dashboard'),
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
        ),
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
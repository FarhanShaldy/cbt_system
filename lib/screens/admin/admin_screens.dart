// Placeholder screens for admin navigation
// These would be implemented with full functionality in a real app

import 'package:flutter/material.dart';

class AdminExamsScreen extends StatelessWidget {
  const AdminExamsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Semua Ujian'),
      ),
      body: const Center(
        child: Text(
          'Semua Ujian Administrator\n(Akan segera tersedia)',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}


class SystemSettingsScreen extends StatelessWidget {
  const SystemSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Sistem'),
      ),
      body: const Center(
        child: Text(
          'Pengaturan Sistem Administrator\n(Akan segera tersedia)',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
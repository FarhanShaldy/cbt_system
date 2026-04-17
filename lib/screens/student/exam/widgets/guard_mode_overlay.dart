// lib/screens/student/exam/widgets/guard_mode_overlay.dart
// Overlay yang muncul di web saat siswa keluar fullscreen
// Memblokir akses ujian sampai siswa klik [Kembali ke Layar Ujian]

import 'package:flutter/material.dart';
import '../../../../services/guard_mode_service.dart';
import '../../../../theme/app_theme.dart';

class GuardModeOverlay extends StatelessWidget {
  final VoidCallback onReturnToExam;

  const GuardModeOverlay({super.key, required this.onReturnToExam});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.92),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.amber,
                size: 72,
              ),
              const SizedBox(height: 24),
              const Text(
                'PERINGATAN',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Kamu terdeteksi keluar dari layar ujian.\nAktivitas ini telah dicatat.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () {
                  GuardModeService.reenterFullscreen();
                  onReturnToExam();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
                icon: const Icon(Icons.fullscreen),
                label: const Text(
                  'Kembali ke Layar Ujian',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// FILE   : keyboard_shortcuts_dialog.dart
// Fungsi : Dialog info shortcut keyboard
// Methods: showKeyboardShortcutsDialog()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../../../theme/app_theme.dart';

void showKeyboardShortcutsDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.keyboard, color: AppTheme.primaryBlue),
          SizedBox(width: 8),
          Text('Shortcut Keyboard'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Navigasi:',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildShortcutItem(context, '← →', 'Soal sebelumnya/selanjutnya'),
          _buildShortcutItem(context, '↑ ↓', 'Buka/tutup grid soal'),
          _buildShortcutItem(
              context, 'Enter/Space', 'Kumpulkan ujian (soal terakhir)'),
          const SizedBox(height: 16),
          const Text('Tips:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('• Tombol navigasi disabled saat loading'),
          const Text('• Auto-save setiap jawaban'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Mengerti'),
        ),
      ],
    ),
  );
}

Widget _buildShortcutItem(BuildContext context, String keys, String description) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.3),
            ),
          ),
          child: Text(
            keys,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(description, style: const TextStyle(fontSize: 14)),
      ],
    ),
  );
}

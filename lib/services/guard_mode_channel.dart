// lib/services/guard_mode_channel.dart
// Wrapper MethodChannel untuk memanggil Android startLockTask/stopLockTask

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class GuardModeChannel {
  static const _channel =
      MethodChannel('com.example.cbt_system/screen_pinning');

  // Return true jika berhasil, false jika gagal (misal perangkat tidak support)
  static Future<bool> startLockTask() async {
    if (kIsWeb) return false;
    try {
      final result = await _channel.invokeMethod<bool>('startLockTask');
      return result ?? false;
    } catch (e) {
      debugPrint('GuardModeChannel: startLockTask error: $e');
      return false;
    }
  }

  static Future<void> stopLockTask() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('stopLockTask');
    } catch (e) {
      debugPrint('GuardModeChannel: stopLockTask error: $e');
    }
  }
}

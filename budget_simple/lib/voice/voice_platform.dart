import 'package:budget_simple/security/app_lock.dart';
import 'package:flutter/services.dart';

/// Android records, plays and seals in memory (VoiceBridge.kt). Dart only
/// holds sealed bytes, except while building or restoring an encrypted backup.
class VoicePlatform {
  static const channel = MethodChannel('allowance_privacy/voice');
  static const maxSeconds = 60;

  /// The system permission dialog must not count as leaving the app.
  Future<bool> requestPermission() async =>
      await withOwnSheet<bool?>(
          () => channel.invokeMethod<bool>('requestPermission')) ??
      false;
  Future<void> start() => channel.invokeMethod('start');

  /// Null when the recording was too short to contain audio.
  Future<({Uint8List sealed, int ms})?> stop() async {
    final value = await channel.invokeMapMethod<String, dynamic>('stop');
    if (value == null) return null;
    return (sealed: value['sealed'] as Uint8List, ms: value['ms'] as int);
  }

  Future<void> cancel() => channel.invokeMethod('cancel');

  /// Completes when playback ends or is stopped, not when it is paused.
  Future<void> play(Uint8List sealed, {int from = 0}) =>
      channel.invokeMethod('play', {'bytes': sealed, 'from': from});
  Future<void> pause() => channel.invokeMethod('pause');
  Future<void> resume() => channel.invokeMethod('resume');
  Future<void> seek(int ms) => channel.invokeMethod('seek', {'ms': ms});

  /// Null when nothing is loaded.
  Future<({int ms, int total})?> progress() async {
    final value = await channel.invokeMapMethod<String, int>('progress');
    return value == null ? null : (ms: value['ms']!, total: value['total']!);
  }

  Future<void> stopPlayback() => channel.invokeMethod('stopPlayback');

  Future<Uint8List> seal(Uint8List plain) async =>
      (await channel.invokeMethod<Uint8List>('seal', {'bytes': plain}))!;
  Future<Uint8List> unseal(Uint8List sealed) async =>
      (await channel.invokeMethod<Uint8List>('unseal', {'bytes': sealed}))!;
}

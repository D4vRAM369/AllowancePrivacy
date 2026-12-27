import 'dart:async';

import 'package:budget_simple/database/tables.dart';
import 'package:budget_simple/struct/database_global.dart';
import 'package:budget_simple/voice/voice_platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum _VoiceState { idle, busy, recording, playing, paused }

String _clock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Microphone row of the movement dialog: record, play, replace and delete.
class VoiceNoteRow extends StatefulWidget {
  const VoiceNoteRow(
      {super.key,
      required this.transaction,
      required this.onRecording,
      this.platform});
  final Transaction transaction;

  /// Lets the dialog stay open while recording, so a stray tap loses nothing.
  final ValueChanged<bool> onRecording;
  final VoicePlatform? platform;

  @override
  State<VoiceNoteRow> createState() => _VoiceNoteRowState();
}

class _VoiceNoteRowState extends State<VoiceNoteRow>
    with WidgetsBindingObserver {
  late final platform = widget.platform ?? VoicePlatform();
  late int? voiceMs = widget.transaction.voiceMs;
  var state = _VoiceState.idle;
  int seconds = 0;
  Timer? timer;

  /// Playback position and length in ms; [drag] is the thumb while held.
  int position = 0;
  int? total;
  double? drag;

  bool get _loaded =>
      state == _VoiceState.playing || state == _VoiceState.paused;
  String? error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    if (state == _VoiceState.recording) platform.cancel().ignore();
    if (_loaded) platform.stopPlayback().ignore();
    super.dispose();
  }

  /// Never keep the microphone or the speaker on in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle != AppLifecycleState.paused) return;
    if (state == _VoiceState.recording) _save();
    // Stopping, unlike pausing, wipes the decrypted audio from memory.
    if (_loaded) platform.stopPlayback().ignore();
  }

  void _set(_VoiceState next, {String? message}) {
    if (!mounted) return;
    setState(() {
      state = next;
      error = message;
    });
    widget.onRecording(next == _VoiceState.recording);
  }

  Future<void> _record() async {
    _set(_VoiceState.busy);
    try {
      if (!await platform.requestPermission()) {
        _set(_VoiceState.idle,
            message:
                'Sin permiso de micrófono. Puedes activarlo en los ajustes de Android.');
        return;
      }
      if (!mounted) return;
      await platform.start();
      if (!mounted) {
        await platform.cancel();
        return;
      }
      seconds = 0;
      _set(_VoiceState.recording);
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() => seconds++);
        if (seconds >= VoicePlatform.maxSeconds) _save();
      });
    } on PlatformException catch (e) {
      _set(_VoiceState.idle, message: e.message);
    }
  }

  Future<void> _save() async {
    if (state != _VoiceState.recording) return;
    timer?.cancel();
    _set(_VoiceState.busy);
    try {
      final note = await platform.stop();
      if (note == null) {
        _set(_VoiceState.idle, message: 'Grabación demasiado corta.');
        return;
      }
      await database.setVoiceNote(widget.transaction.id, note.sealed, note.ms);
      voiceMs = note.ms;
      total = null;
      _set(_VoiceState.idle);
    } on VoiceQuotaException {
      _set(_VoiceState.idle,
          message:
              'Espacio para notas de voz lleno. Borra alguna para grabar otra.');
    } catch (_) {
      _set(_VoiceState.idle, message: 'No se pudo guardar la nota de voz.');
    }
  }

  Future<void> _play({int from = 0}) async {
    _set(_VoiceState.busy);
    String? message;
    try {
      final sealed = await database.getVoiceNote(widget.transaction.id);
      if (sealed == null || !mounted) return _set(_VoiceState.idle);
      position = from;
      _set(_VoiceState.playing);
      timer = Timer.periodic(
          const Duration(milliseconds: 200), (_) => _refresh().ignore());
      await platform.play(sealed, from: from);
    } catch (_) {
      message = 'No se pudo reproducir la nota de voz.';
    }
    timer?.cancel();
    position = 0;
    drag = null;
    _set(_VoiceState.idle, message: message);
  }

  Future<void> _refresh() async {
    if (state != _VoiceState.playing || drag != null) return;
    final now = await platform.progress();
    if (now == null || !mounted) return;
    if (state != _VoiceState.playing || drag != null) return;
    setState(() {
      position = now.ms;
      if (now.total > 0) total = now.total;
    });
  }

  Future<void> _togglePause() async {
    final before = state;
    final pausing = before == _VoiceState.playing;
    try {
      await (pausing ? platform.pause() : platform.resume());
    } on PlatformException {
      return;
    }
    // The note may have ended meanwhile.
    if (state != before) return;
    _set(pausing ? _VoiceState.paused : _VoiceState.playing);
  }

  Future<void> _seek(double value) async {
    final ms = value.round();
    if (!_loaded) {
      drag = null;
      return _play(from: ms);
    }
    try {
      await platform.seek(ms);
      if (_loaded) position = ms;
    } on PlatformException {
      // Keeps the previous position.
    }
    if (mounted) setState(() => drag = null);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Borrar nota de voz'),
        content: const Text('No se podrá recuperar.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Borrar')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (_loaded) await platform.stopPlayback();
      await database.deleteVoiceNote(widget.transaction.id);
      voiceMs = null;
      _set(_VoiceState.idle);
    } catch (_) {
      _set(_VoiceState.idle, message: 'No se pudo borrar la nota de voz.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ms = voiceMs;
    final (icon, tooltip, action, label) = switch (state) {
      _VoiceState.recording => (
          Icons.stop_rounded,
          'Detener y guardar',
          _save,
          'Grabando ${_clock(seconds)} / ${_clock(VoicePlatform.maxSeconds)}'
        ),
      _VoiceState.playing => (Icons.pause_rounded, 'Pausar', _togglePause, ''),
      _VoiceState.paused => (
          Icons.play_arrow_rounded,
          'Reanudar',
          _togglePause,
          ''
        ),
      _ when ms != null => (
          Icons.play_arrow_rounded,
          'Reproducir nota de voz',
          _play,
          ''
        ),
      _ => (
          Icons.mic_none_rounded,
          'Grabar nota de voz',
          _record,
          'Añadir nota de voz'
        ),
    };
    final recording = state == _VoiceState.recording;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          IconButton.filledTonal(
            tooltip: tooltip,
            style: recording
                ? IconButton.styleFrom(
                    backgroundColor: colors.errorContainer,
                    foregroundColor: colors.onErrorContainer)
                : null,
            onPressed: state == _VoiceState.busy ? null : action,
            icon: Icon(icon),
          ),
          const SizedBox(width: 10),
          Expanded(child: ms == null ? Text(label) : _seekBar(total ?? ms)),
          if (ms != null)
            IconButton(
              tooltip: 'Borrar nota de voz',
              onPressed: state == _VoiceState.busy ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ]),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(error!, style: TextStyle(color: colors.error)),
          ),
      ],
    );
  }

  Widget _seekBar(int length) {
    final value = (drag ?? position.toDouble()).clamp(0.0, length.toDouble());
    String text(double ms) =>
        '${_clock(ms ~/ 1000)} / ${_clock((length / 1000).round())}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14)),
          child: Slider(
            max: length.toDouble(),
            value: value,
            semanticFormatterCallback: text,
            onChanged: state == _VoiceState.busy
                ? null
                : (next) => setState(() => drag = next),
            onChangeEnd: _seek,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 14),
          child:
              Text(text(value), style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}

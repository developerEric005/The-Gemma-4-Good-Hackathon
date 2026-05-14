// EdgeClass AI — Audio Service
// Handles microphone recording and audio playback.
import 'dart:io';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../config/api_config.dart';

class AudioService {
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  final AudioPlayer _player = AudioPlayer();
  bool _recorderInitialized = false;
  String? _currentRecordingPath;

  // ── Permissions ───────────────────────────────────────────────────────────

  Future<bool> requestMicPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  // ── Recording ─────────────────────────────────────────────────────────────

  Future<void> initRecorder() async {
    if (!_recorderInitialized) {
      await _recorder.openRecorder();
      _recorderInitialized = true;
    }
  }

  Future<void> startRecording() async {
    await initRecorder();
    final dir = await getTemporaryDirectory();
    _currentRecordingPath = p.join(
      dir.path,
      'ec_recording_${DateTime.now().millisecondsSinceEpoch}.wav',
    );
    await _recorder.startRecorder(
      toFile: _currentRecordingPath,
      codec: Codec.pcm16WAV,
      sampleRate: 16000,    // Required by Vosk
      numChannels: 1,       // Mono required by Vosk
    );
  }

  Future<File?> stopRecording() async {
    final path = await _recorder.stopRecorder();
    if (path == null) return null;
    final file = File(path);
    return file.existsSync() ? file : null;
  }

  bool get isRecording => _recorder.isRecording;

  Stream<RecordingDisposition>? get onRecorderStateChanged =>
      _recorder.onProgress;

  // ── Playback ──────────────────────────────────────────────────────────────

  Future<void> playFromUrl(String audioUrl) async {
    final fullUrl = audioUrl.startsWith('http')
        ? audioUrl
        : '${ApiConfig.baseUrl}$audioUrl';
    await _player.play(UrlSource(fullUrl));
  }

  Future<void> playFromFile(String filePath) async {
    await _player.play(DeviceFileSource(filePath));
  }

  Future<void> stopPlayback() async {
    await _player.stop();
  }

  Future<void> pausePlayback() async {
    await _player.pause();
  }

  PlayerState get playerState => _player.state;

  Stream<PlayerState> get onPlayerStateChanged => _player.onPlayerStateChanged;
  Stream<Duration> get onPositionChanged => _player.onPositionChanged;
  Stream<Duration?> get onDurationChanged => _player.onDurationChanged;

  // ── Cleanup ───────────────────────────────────────────────────────────────

  Future<void> dispose() async {
    await _recorder.closeRecorder();
    await _player.dispose();
    _recorderInitialized = false;
  }
}

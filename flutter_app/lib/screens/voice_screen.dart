// EdgeClass AI — Voice Screen
// Full duplex voice interaction: press-hold-speak → STT → Gemma → TTS → playback
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:uuid/uuid.dart';
import '../services/api_service.dart';
import '../services/audio_service.dart';
import '../widgets/mic_button.dart';
import '../widgets/language_toggle.dart';
import '../widgets/audio_player_widget.dart';

enum VoiceState { idle, recording, processing, playing, error }

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});
  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  final AudioService _audio = AudioService();
  final ApiService _api = ApiService();

  VoiceState _state = VoiceState.idle;
  String _language = 'auto';
  String _displayLang = 'en';

  String _transcribedText = '';
  String _responseText = '';
  String _audioUrl = '';
  String _errorMessage = '';

  // History of voice turns
  final List<_VoiceTurn> _history = [];

  @override
  void initState() {
    super.initState();
    _audio.requestMicPermission();
  }

  @override
  void dispose() {
    _audio.dispose();
    _api.dispose();
    super.dispose();
  }

  // ── Recording ──────────────────────────────────────────────────────────────

  Future<void> _startRecording() async {
    final granted = await _audio.requestMicPermission();
    if (!granted) {
      _showError('Microphone permission denied.');
      return;
    }
    try {
      await _audio.startRecording();
      setState(() {
        _state = VoiceState.recording;
        _transcribedText = '';
        _responseText = '';
        _audioUrl = '';
        _errorMessage = '';
      });
    } catch (e) {
      _showError('Could not start recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    if (_state != VoiceState.recording) return;
    setState(() => _state = VoiceState.processing);

    final file = await _audio.stopRecording();
    if (file == null) {
      _showError('No audio recorded.');
      return;
    }

    await _processAudio(file);
  }

  Future<void> _processAudio(File audioFile) async {
    try {
      final result = await _api.sendVoiceFullPipeline(
        audioFile: audioFile,
        language: _language,
      );

      if (result['error'] != null && result['error'].toString().isNotEmpty) {
        _showError(result['error']);
        return;
      }

      final transcribed = result['transcribed'] ?? '';
      final response = result['response'] ?? '';
      final detectedLang = result['language'] ?? 'en';
      final audioUrl = result['audio_url'] ?? '';

      setState(() {
        _transcribedText = transcribed;
        _responseText = response;
        _audioUrl = audioUrl;
        _displayLang = detectedLang;
        _state = audioUrl.isNotEmpty ? VoiceState.playing : VoiceState.idle;

        _history.add(_VoiceTurn(
          question: transcribed,
          answer: response,
          audioUrl: audioUrl,
          language: detectedLang,
          timestamp: DateTime.now(),
        ));
      });

      // Auto-play response audio
      if (audioUrl.isNotEmpty) {
        await _audio.playFromUrl(audioUrl);
      }
    } catch (e) {
      _showError('Processing error: $e');
    }
  }

  void _showError(String msg) {
    setState(() {
      _errorMessage = msg;
      _state = VoiceState.error;
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Tutor'),
        actions: [
          LanguageToggle(
            currentLanguage: _displayLang,
            onChanged: (l) => setState(() {
              _displayLang = l;
              _language = l;
            }),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _history.isEmpty
                ? _buildIdleView()
                : _buildHistoryView(),
          ),
          _buildControlPanel(),
        ],
      ),
    );
  }

  Widget _buildIdleView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF00C896)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withOpacity(0.4),
                  blurRadius: 40,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Icon(Icons.mic_rounded, color: Colors.white, size: 52),
          ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
          const SizedBox(height: 28),
          Text(
            'Hold the mic button\nand speak your question',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Supports English and Kiswahili',
            style: TextStyle(color: Colors.white38, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryView() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _history.length,
      itemBuilder: (_, i) => _buildHistoryTile(_history[i]),
    );
  }

  Widget _buildHistoryTile(_VoiceTurn turn) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          // Question
          ListTile(
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF6C63FF).withOpacity(0.2),
              ),
              child: const Icon(Icons.person, color: Color(0xFF6C63FF), size: 18),
            ),
            title: Text(turn.question,
                style: const TextStyle(color: Colors.white, fontSize: 14)),
            subtitle: Row(
              children: [
                const Icon(Icons.mic, size: 11, color: Colors.white38),
                const SizedBox(width: 4),
                Text(
                  turn.language == 'sw' ? 'Kiswahili' : 'English',
                  style: const TextStyle(fontSize: 11, color: Colors.white38),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          // Answer
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                            colors: [Color(0xFF00C896), Color(0xFF6C63FF)]),
                      ),
                      child: const Icon(Icons.auto_awesome, size: 12, color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    const Text('EdgeClass AI',
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.white54,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(turn.answer,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 14, height: 1.5)),
                if (turn.audioUrl.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  AudioPlayerWidget(audioUrl: turn.audioUrl),
                ],
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.1);
  }

  Widget _buildControlPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
      decoration: const BoxDecoration(
        color: Color(0xFF0F0F1A),
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: Column(
        children: [
          // Status text
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              _statusText,
              key: ValueKey(_state),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _stateColor,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Transcribed text preview
          if (_transcribedText.isNotEmpty && _state == VoiceState.processing)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.mic, size: 14, color: Colors.white38),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _transcribedText,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          // Mic button
          MicButton(
            isRecording: _state == VoiceState.recording,
            isProcessing: _state == VoiceState.processing,
            onRecordStart: _startRecording,
            onRecordStop: _stopRecording,
            size: 80,
          ),
          const SizedBox(height: 12),
          const Text(
            'Press and hold to speak',
            style: TextStyle(fontSize: 12, color: Colors.white30),
          ),
        ],
      ),
    );
  }

  String get _statusText {
    switch (_state) {
      case VoiceState.idle:
        return 'Ready to listen';
      case VoiceState.recording:
        return '🎙️ Recording... speak now';
      case VoiceState.processing:
        return '⚡ Processing your question...';
      case VoiceState.playing:
        return '🔊 Playing response';
      case VoiceState.error:
        return '⚠️ $_errorMessage';
    }
  }

  Color get _stateColor {
    switch (_state) {
      case VoiceState.recording:
        return const Color(0xFFFF4444);
      case VoiceState.processing:
        return const Color(0xFFFFB74D);
      case VoiceState.playing:
        return const Color(0xFF00C896);
      case VoiceState.error:
        return Colors.red;
      default:
        return Colors.white54;
    }
  }
}

class _VoiceTurn {
  final String question;
  final String answer;
  final String audioUrl;
  final String language;
  final DateTime timestamp;

  _VoiceTurn({
    required this.question,
    required this.answer,
    required this.audioUrl,
    required this.language,
    required this.timestamp,
  });
}

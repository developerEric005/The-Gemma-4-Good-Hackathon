// EdgeClass AI — Mic Button Widget
// Press-and-hold to record, release to stop.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class MicButton extends StatefulWidget {
  final VoidCallback onRecordStart;
  final VoidCallback onRecordStop;
  final bool isRecording;
  final bool isProcessing;
  final double size;

  const MicButton({
    super.key,
    required this.onRecordStart,
    required this.onRecordStop,
    this.isRecording = false,
    this.isProcessing = false,
    this.size = 80,
  });

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(MicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isRecording) {
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final recordingColor = const Color(0xFFFF4444);

    return GestureDetector(
      onLongPressStart: (_) => widget.onRecordStart(),
      onLongPressEnd: (_) => widget.onRecordStop(),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pulse rings when recording
          if (widget.isRecording)
            AnimatedBuilder(
              animation: _pulseController,
              builder: (_, __) => Container(
                width: widget.size + 40 + (_pulseController.value * 20),
                height: widget.size + 40 + (_pulseController.value * 20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: recordingColor.withOpacity(0.15 * (1 - _pulseController.value)),
                ),
              ),
            ),
          if (widget.isRecording)
            Container(
              width: widget.size + 20,
              height: widget.size + 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: recordingColor.withOpacity(0.25),
              ),
            ),

          // Main button
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: widget.isRecording
                    ? [recordingColor, const Color(0xFFFF6B6B)]
                    : widget.isProcessing
                        ? [Colors.grey.shade700, Colors.grey.shade600]
                        : [primaryColor, const Color(0xFF9C88FF)],
              ),
              boxShadow: [
                BoxShadow(
                  color: (widget.isRecording ? recordingColor : primaryColor)
                      .withOpacity(0.5),
                  blurRadius: widget.isRecording ? 24 : 16,
                  spreadRadius: widget.isRecording ? 4 : 2,
                ),
              ],
            ),
            child: widget.isProcessing
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : Icon(
                    widget.isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                    color: Colors.white,
                    size: widget.size * 0.42,
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Waveform Visualizer ────────────────────────────────────────────────────────

class WaveformVisualizer extends StatefulWidget {
  final bool isActive;
  const WaveformVisualizer({super.key, this.isActive = false});

  @override
  State<WaveformVisualizer> createState() => _WaveformVisualizerState();
}

class _WaveformVisualizerState extends State<WaveformVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    if (widget.isActive) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(WaveformVisualizer old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.isActive) {
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(12, (i) {
            final t = _controller.value;
            final wave = (i % 4 == 0)
                ? t
                : (i % 4 == 1)
                    ? 1 - t
                    : (i % 4 == 2)
                        ? t * 0.6
                        : 1 - t * 0.6;
            final height = widget.isActive ? (8 + wave * 32) : 8.0;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 4,
              height: height,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.7 + wave * 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }
}

// EdgeClass AI — QR Classroom Screen
// Generate QR code for session, scan to join, Wi-Fi sync mode.
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/qr_service.dart';

class QrScreen extends StatefulWidget {
  const QrScreen({super.key});
  @override
  State<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends State<QrScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _sessionToken;
  String? _scannedToken;
  Map<String, String>? _parsedSession;
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _generateSession();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _generateSession() {
    final token = QrService.generateSessionToken(teacherId: 'TCH001');
    setState(() => _sessionToken = token);
  }

  void _onQrDetected(BarcodeCapture capture) {
    if (!_scanning) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    final raw = barcode!.rawValue!;
    final parsed = QrService.parseSessionToken(raw);

    setState(() {
      _scannedToken = raw;
      _parsedSession = parsed;
      _scanning = false;
    });

    if (parsed != null) {
      QrService.saveJoinedSession(raw);
      _showJoinDialog(parsed);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid QR code. Not an EdgeClass session.')),
      );
    }
  }

  void _showJoinDialog(Map<String, String> session) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF00C896)),
            SizedBox(width: 10),
            Text('Session Found!', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('Session ID', session['session_id'] ?? ''),
            const SizedBox(height: 8),
            _infoRow('Teacher', session['teacher_id'] ?? ''),
            const SizedBox(height: 16),
            const Text(
              'You will join this classroom session over local Wi-Fi.',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✅ Joined classroom session!'),
                  backgroundColor: Color(0xFF00C896),
                ),
              );
            },
            child: const Text('Join Session'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      children: [
        Text('$label: ',
            style: const TextStyle(color: Colors.white54, fontSize: 13)),
        Text(value,
            style: const TextStyle(
                color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Classroom'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF6C63FF),
          unselectedLabelColor: Colors.white38,
          indicatorColor: const Color(0xFF6C63FF),
          tabs: const [
            Tab(icon: Icon(Icons.qr_code_rounded), text: 'Generate'),
            Tab(icon: Icon(Icons.qr_code_scanner_rounded), text: 'Scan & Join'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildGenerateTab(),
          _buildScanTab(),
        ],
      ),
    );
  }

  // ── Generate Tab ──────────────────────────────────────────────────────────

  Widget _buildGenerateTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Text(
            'Create Classroom Session',
            style: TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Show this QR code to students. They scan it to join your session over local Wi-Fi.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 32),
          if (_sessionToken != null) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6C63FF).withOpacity(0.3),
                    blurRadius: 30,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: QrImageView(
                data: _sessionToken!,
                version: QrVersions.auto,
                size: 220,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Color(0xFF6C63FF),
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.circle,
                  color: Color(0xFF0F0F1A),
                ),
              ),
            ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),
            const SizedBox(height: 24),
            // Session info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                children: [
                  _sessionInfoRow(Icons.wifi_rounded, 'Mode', 'Local Wi-Fi only (offline)'),
                  const Divider(color: Colors.white10),
                  _sessionInfoRow(Icons.people_rounded, 'Capacity', 'Up to 30 students'),
                  const Divider(color: Colors.white10),
                  _sessionInfoRow(Icons.timer_rounded, 'Expires', 'After session ends'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _generateSession,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Generate New Code'),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sessionInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white38),
          const SizedBox(width: 10),
          Text('$label: ', style: const TextStyle(color: Colors.white54, fontSize: 13)),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 13)),
        ],
      ),
    );
  }

  // ── Scan Tab ───────────────────────────────────────────────────────────────

  Widget _buildScanTab() {
    return Column(
      children: [
        // Scanner box
        Expanded(
          flex: 3,
          child: Stack(
            children: [
              MobileScanner(
                onDetect: _scanning ? _onQrDetected : (_) {},
              ),
              // Scanning overlay
              Positioned.fill(
                child: Center(
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _scanning
                            ? const Color(0xFF00C896)
                            : Colors.white54,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Controls
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  _scanning
                      ? '🔍 Point camera at teacher\'s QR code'
                      : _parsedSession != null
                          ? '✅ Session scanned successfully!'
                          : 'Tap to start scanning',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _scanning ? const Color(0xFF00C896) : Colors.white60,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => setState(() => _scanning = !_scanning),
                  icon: Icon(_scanning ? Icons.stop_rounded : Icons.qr_code_scanner_rounded),
                  label: Text(_scanning ? 'Stop Scanning' : 'Start Scanning'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _scanning
                        ? Colors.red
                        : const Color(0xFF00C896),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// EdgeClass AI — QR Code Service
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

class QrService {
  static const _sessionKey = 'qr_session_id';

  /// Generate a new classroom session token (QR content)
  static String generateSessionToken({String? teacherId}) {
    final random = Random.secure();
    final id = List.generate(8, (_) => random.nextInt(36).toRadixString(36)).join().toUpperCase();
    final ts = DateTime.now().millisecondsSinceEpoch;
    return 'EDGECLASS:SESSION:${teacherId ?? "TCH"}:$id:$ts';
  }

  /// Parse a scanned QR token into its components
  static Map<String, String>? parseSessionToken(String raw) {
    final parts = raw.split(':');
    if (parts.length < 5 || parts[0] != 'EDGECLASS' || parts[1] != 'SESSION') {
      return null;
    }
    return {
      'teacher_id': parts[2],
      'session_id': parts[3],
      'timestamp': parts[4],
    };
  }

  /// Store last joined session
  static Future<void> saveJoinedSession(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, token);
  }

  /// Retrieve last joined session
  static Future<String?> getLastSession() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_sessionKey);
  }
}

// EdgeClass AI — API Configuration
// Change BASE_URL to your backend's local IP when running on a physical device.

class ApiConfig {
  // For Android emulator testing, use 10.0.2.2 (maps to host localhost).
  // For physical device on same Wi-Fi: use your PC's local IP, e.g. 192.168.1.100
  static const String baseUrl = 'http://10.19.68.87:34130';

  // Endpoints
  static const String chat = '$baseUrl/chat';
  static const String voiceTranscribe = '$baseUrl/voice/transcribe';
  static const String voiceChat = '$baseUrl/voice/chat';
  static const String voiceFullPipeline = '$baseUrl/voice/full-pipeline';
  static const String imageQuery = '$baseUrl/image-query';
  static const String quiz = '$baseUrl/quiz';
  static const String quizResult = '$baseUrl/quiz/result';
  static const String progress = '$baseUrl/progress';
  static const String indexDocuments = '$baseUrl/documents/index';
  static const String health = '$baseUrl/health';

  // Timeout settings
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 60);

  // Student ID (in production, derive from device ID or login)
  static const String defaultStudentId = 'student_001';
}

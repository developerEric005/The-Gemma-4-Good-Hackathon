// EdgeClass AI — API Service
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../config/api_config.dart';
import '../models/message.dart';

class ApiService {
  final http.Client _client = http.Client();

  // ── Chat ──────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> sendChat({
    required String text,
    String language = 'en',
    String studentId = ApiConfig.defaultStudentId,
    bool useRag = true,
  }) async {
    final response = await _client
        .post(
          Uri.parse(ApiConfig.chat),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'text': text,
            'language': language,
            'student_id': studentId,
            'use_rag': useRag,
          }),
        )
        .timeout(ApiConfig.receiveTimeout);
    return _handleResponse(response);
  }

  // ── Voice ─────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> transcribeAudio({
    required File audioFile,
    String language = 'en',
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(ApiConfig.voiceTranscribe),
    );
    request.files.add(await http.MultipartFile.fromPath(
      'audio',
      audioFile.path,
      contentType: MediaType('audio', 'wav'),
    ));
    request.fields['language'] = language;

    final streamed = await request.send().timeout(ApiConfig.receiveTimeout);
    final response = await http.Response.fromStream(streamed);
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> sendVoiceFullPipeline({
    required File audioFile,
    String language = 'auto',
    String studentId = ApiConfig.defaultStudentId,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(ApiConfig.voiceFullPipeline),
    );
    request.files.add(await http.MultipartFile.fromPath(
      'audio',
      audioFile.path,
      contentType: MediaType('audio', 'wav'),
    ));
    request.fields['language'] = language;
    request.fields['student_id'] = studentId;

    final streamed = await request.send().timeout(ApiConfig.receiveTimeout);
    final response = await http.Response.fromStream(streamed);
    return _handleResponse(response);
  }

  // ── Image Query ───────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> sendImageQuery({
    required File imageFile,
    String language = 'en',
    String studentId = ApiConfig.defaultStudentId,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(ApiConfig.imageQuery),
    );
    request.files.add(await http.MultipartFile.fromPath(
      'image',
      imageFile.path,
      contentType: MediaType('image', 'jpeg'),
    ));
    request.fields['language'] = language;
    request.fields['student_id'] = studentId;

    final streamed = await request.send().timeout(ApiConfig.receiveTimeout);
    final response = await http.Response.fromStream(streamed);
    return _handleResponse(response);
  }

  // ── Quiz ──────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> generateQuiz({
    required String topic,
    int count = 5,
    String language = 'en',
    String difficulty = 'medium',
  }) async {
    final response = await _client
        .post(
          Uri.parse(ApiConfig.quiz),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'topic': topic,
            'count': count,
            'language': language,
            'difficulty': difficulty,
          }),
        )
        .timeout(ApiConfig.receiveTimeout);
    return _handleResponse(response);
  }

  Future<void> submitQuizResult({
    required String studentId,
    required String topic,
    required int score,
    required int total,
    String language = 'en',
  }) async {
    await _client
        .post(
          Uri.parse(ApiConfig.quizResult),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'student_id': studentId,
            'topic': topic,
            'score': score,
            'total': total,
            'language': language,
          }),
        )
        .timeout(ApiConfig.connectTimeout);
  }

  // ── Progress ──────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getAllProgress() async {
    final response = await _client
        .get(Uri.parse(ApiConfig.progress))
        .timeout(ApiConfig.connectTimeout);
    return _handleResponse(response);
  }

  // ── Health ────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> checkHealth() async {
    try {
      final response = await _client
          .get(Uri.parse(ApiConfig.health))
          .timeout(const Duration(seconds: 5));
      return _handleResponse(response);
    } catch (e) {
      return {'status': 'offline', 'error': e.toString()};
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw ApiException(
      statusCode: response.statusCode,
      message: 'API error: ${response.statusCode} — ${response.body}',
    );
  }

  void dispose() => _client.close();
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException({required this.statusCode, required this.message});
  @override
  String toString() => 'ApiException($statusCode): $message';
}

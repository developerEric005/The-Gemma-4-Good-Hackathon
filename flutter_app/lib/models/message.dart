// EdgeClass AI — Message Model
import 'package:flutter/material.dart';

enum MessageRole { user, assistant }
enum MessageType { text, voice, image }

class Message {
  final String id;
  final String content;
  final MessageRole role;
  final MessageType type;
  final String language;
  final String? audioUrl;
  final List<String> sources;
  final String? toolUsed;
  final DateTime timestamp;
  bool isLoading;

  Message({
    required this.id,
    required this.content,
    required this.role,
    this.type = MessageType.text,
    this.language = 'en',
    this.audioUrl,
    this.sources = const [],
    this.toolUsed,
    DateTime? timestamp,
    this.isLoading = false,
  }) : timestamp = timestamp ?? DateTime.now();

  factory Message.loading() => Message(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '',
        role: MessageRole.assistant,
        isLoading: true,
      );

  factory Message.fromJson(Map<String, dynamic> json, String userQuery) => Message(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: json['response'] ?? json['response_text'] ?? '',
        role: MessageRole.assistant,
        language: json['language'] ?? 'en',
        audioUrl: json['audio_url'],
        sources: List<String>.from(json['sources'] ?? []),
        toolUsed: json['tool_used'],
      );

  bool get isUser => role == MessageRole.user;
  bool get isAssistant => role == MessageRole.assistant;
  bool get hasAudio => audioUrl != null && audioUrl!.isNotEmpty;
  bool get hasSources => sources.isNotEmpty;
}

// ── Quiz Models ───────────────────────────────────────────────────────────────

class QuizOption {
  final String label;
  final String text;
  QuizOption({required this.label, required this.text});
  factory QuizOption.fromJson(Map<String, dynamic> json) =>
      QuizOption(label: json['label'] ?? '', text: json['text'] ?? '');
}

class QuizQuestion {
  final String question;
  final List<QuizOption> options;
  final String correctAnswer;
  final String explanation;
  String? selectedAnswer;

  QuizQuestion({
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
        question: json['question'] ?? '',
        options: (json['options'] as List<dynamic>? ?? [])
            .map((o) => QuizOption.fromJson(o))
            .toList(),
        correctAnswer: json['correct_answer'] ?? 'A',
        explanation: json['explanation'] ?? '',
      );

  bool get isAnswered => selectedAnswer != null;
  bool get isCorrect => selectedAnswer == correctAnswer;
}

// ── Progress Models ───────────────────────────────────────────────────────────

class TopicStats {
  final String topic;
  final int sessions;
  final double avgScore;
  final String lastActive;

  TopicStats({
    required this.topic,
    required this.sessions,
    required this.avgScore,
    required this.lastActive,
  });

  factory TopicStats.fromJson(Map<String, dynamic> json) => TopicStats(
        topic: json['topic'] ?? '',
        sessions: json['sessions'] ?? 0,
        avgScore: (json['avg_score'] ?? 0).toDouble(),
        lastActive: json['last_active'] ?? '',
      );

  Color get statusColor {
    if (avgScore >= 75) return const Color(0xFF00C896);
    if (avgScore >= 50) return const Color(0xFFFFB74D);
    return const Color(0xFFFF5252);
  }
}

class StudentProgress {
  final String studentId;
  final int totalSessions;
  final List<TopicStats> topics;
  final List<String> weakTopics;

  StudentProgress({
    required this.studentId,
    required this.totalSessions,
    required this.topics,
    required this.weakTopics,
  });

  factory StudentProgress.fromJson(Map<String, dynamic> json) => StudentProgress(
        studentId: json['student_id'] ?? '',
        totalSessions: json['total_sessions'] ?? 0,
        topics: (json['topics'] as List<dynamic>? ?? [])
            .map((t) => TopicStats.fromJson(t))
            .toList(),
        weakTopics: List<String>.from(json['weak_topics'] ?? []),
      );
}

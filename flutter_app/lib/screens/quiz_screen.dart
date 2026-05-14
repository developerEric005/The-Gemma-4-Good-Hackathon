// EdgeClass AI — Quiz Screen
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/message.dart';
import '../services/api_service.dart';
import '../widgets/language_toggle.dart';
import '../config/api_config.dart';

enum QuizState { setup, loading, active, review }

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final _topicController = TextEditingController();
  final _api = ApiService();

  QuizState _state = QuizState.setup;
  String _language = 'en';
  String _difficulty = 'medium';
  int _count = 5;
  String _topic = '';

  List<QuizQuestion> _questions = [];
  int _currentIndex = 0;
  int _score = 0;
  bool _showExplanation = false;

  final List<String> _suggestedTopics = [
    'Biology', 'Mathematics', 'Physics', 'Chemistry',
    'History of Kenya', 'Geography', 'English Grammar', 'Kiswahili',
  ];

  @override
  void dispose() {
    _topicController.dispose();
    _api.dispose();
    super.dispose();
  }

  Future<void> _startQuiz() async {
    if (_topicController.text.trim().isEmpty) return;
    _topic = _topicController.text.trim();

    setState(() => _state = QuizState.loading);

    try {
      final data = await _api.generateQuiz(
        topic: _topic,
        count: _count,
        language: _language,
        difficulty: _difficulty,
      );
      final rawQuestions = (data['questions'] as List<dynamic>? ?? []);
      setState(() {
        _questions = rawQuestions.map((q) => QuizQuestion.fromJson(q)).toList();
        _currentIndex = 0;
        _score = 0;
        _showExplanation = false;
        _state = QuizState.active;
      });
    } catch (e) {
      setState(() => _state = QuizState.setup);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _selectAnswer(String label) {
    if (_questions[_currentIndex].isAnswered) return;
    setState(() {
      _questions[_currentIndex].selectedAnswer = label;
      _showExplanation = true;
      if (_questions[_currentIndex].isCorrect) _score++;
    });
  }

  void _nextQuestion() {
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _showExplanation = false;
      });
    } else {
      _submitResults();
    }
  }

  Future<void> _submitResults() async {
    await _api.submitQuizResult(
      studentId: ApiConfig.defaultStudentId,
      topic: _topic,
      score: _score,
      total: _questions.length,
      language: _language,
    );
    setState(() => _state = QuizState.review);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Practice Quiz'),
        actions: [
          if (_state == QuizState.setup)
            LanguageToggle(
              currentLanguage: _language,
              onChanged: (l) => setState(() => _language = l),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _buildCurrentState(),
      ),
    );
  }

  Widget _buildCurrentState() {
    switch (_state) {
      case QuizState.setup:
        return _buildSetup();
      case QuizState.loading:
        return _buildLoading();
      case QuizState.active:
        return _buildActiveQuiz();
      case QuizState.review:
        return _buildReview();
    }
  }

  // ── Setup ──────────────────────────────────────────────────────────────────

  Widget _buildSetup() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Choose a Topic',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Generate a personalized quiz on any subject',
              style: TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 20),
          TextField(
            controller: _topicController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: _language == 'sw' ? 'Andika mada...' : 'Enter topic (e.g. Photosynthesis)',
              prefixIcon: const Icon(Icons.search_rounded, color: Colors.white38),
            ),
          ),
          const SizedBox(height: 16),
          // Topic chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _suggestedTopics.map((t) => GestureDetector(
              onTap: () => setState(() => _topicController.text = t),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF6C63FF).withOpacity(0.4)),
                ),
                child: Text(t, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ),
            )).toList(),
          ),
          const SizedBox(height: 24),
          // Options
          _buildOptionRow('Questions', [3, 5, 10], _count, (v) => setState(() => _count = v)),
          const SizedBox(height: 16),
          _buildDifficultyRow(),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _startQuiz,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(_language == 'sw' ? 'Anza Mtihani' : 'Start Quiz'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionRow(String label, List<int> options, int selected, ValueChanged<int> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(
          children: options.map((o) => GestureDetector(
            onTap: () => onChanged(o),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: selected == o
                    ? const Color(0xFF6C63FF)
                    : const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected == o ? const Color(0xFF6C63FF) : Colors.white12,
                ),
              ),
              child: Text('$o',
                  style: TextStyle(
                    color: selected == o ? Colors.white : Colors.white54,
                    fontWeight: FontWeight.w600,
                  )),
            ),
          )).toList(),
        ),
      ],
    );
  }

  Widget _buildDifficultyRow() {
    const difficulties = ['easy', 'medium', 'hard'];
    final colors = [const Color(0xFF00C896), const Color(0xFFFFB74D), const Color(0xFFFF5252)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Difficulty', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(
          children: difficulties.asMap().map((i, d) => MapEntry(i, GestureDetector(
            onTap: () => setState(() => _difficulty = d),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: _difficulty == d ? colors[i].withOpacity(0.2) : const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _difficulty == d ? colors[i] : Colors.white12,
                ),
              ),
              child: Text(d.capitalize(),
                  style: TextStyle(
                    color: _difficulty == d ? colors[i] : Colors.white54,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  )),
            ),
          ))).values.toList(),
        ),
      ],
    );
  }

  // ── Loading ────────────────────────────────────────────────────────────────

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Color(0xFF6C63FF)),
          const SizedBox(height: 16),
          Text(
            _language == 'sw' ? 'Inaunda maswali...' : 'Generating quiz questions...',
            style: const TextStyle(color: Colors.white60),
          ),
        ],
      ),
    );
  }

  // ── Active Quiz ────────────────────────────────────────────────────────────

  Widget _buildActiveQuiz() {
    final q = _questions[_currentIndex];
    final progress = (_currentIndex + 1) / _questions.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Progress
          Row(
            children: [
              Text('${_currentIndex + 1}/${_questions.length}',
                  style: const TextStyle(color: Colors.white54, fontSize: 13)),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF6C63FF)),
                    minHeight: 6,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text('Score: $_score',
                  style: const TextStyle(color: Color(0xFF00C896), fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 24),
          // Question
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1A1A3E), Color(0xFF0F2027)]),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Text(q.question,
                style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.5, fontWeight: FontWeight.w600)),
          ).animate().key(ValueKey(_currentIndex)).fadeIn().slideY(begin: -0.1),
          const SizedBox(height: 20),
          // Options
          ...q.options.asMap().map((i, opt) => MapEntry(i, _buildOptionTile(opt, q)
              .animate(delay: Duration(milliseconds: i * 60))
              .key(ValueKey('$_currentIndex-${opt.label}'))
              .fadeIn().slideX(begin: 0.1))).values,
          // Explanation
          if (_showExplanation && q.isAnswered) ...[
            const SizedBox(height: 16),
            _buildExplanation(q),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _nextQuestion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00C896),
                ),
                child: Text(_currentIndex < _questions.length - 1 ? 'Next Question →' : 'Finish Quiz'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOptionTile(QuizOption opt, QuizQuestion q) {
    Color borderColor = Colors.white12;
    Color bgColor = const Color(0xFF1A1A2E);
    Color textColor = Colors.white70;
    bool isCorrect = opt.label == q.correctAnswer;
    bool isSelected = opt.label == q.selectedAnswer;

    if (q.isAnswered) {
      if (isCorrect) {
        borderColor = const Color(0xFF00C896);
        bgColor = const Color(0xFF00C896).withOpacity(0.12);
        textColor = const Color(0xFF00C896);
      } else if (isSelected && !isCorrect) {
        borderColor = const Color(0xFFFF5252);
        bgColor = const Color(0xFFFF5252).withOpacity(0.12);
        textColor = const Color(0xFFFF5252);
      }
    }

    return GestureDetector(
      onTap: () => _selectAnswer(opt.label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected || (q.isAnswered && isCorrect)
                    ? (isCorrect ? const Color(0xFF00C896) : const Color(0xFFFF5252))
                    : Colors.white12,
              ),
              child: Center(
                child: Text(opt.label,
                    style: TextStyle(
                        color: isSelected || (q.isAnswered && isCorrect)
                            ? Colors.white
                            : Colors.white54,
                        fontWeight: FontWeight.w700,
                        fontSize: 14)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(opt.text,
                  style: TextStyle(color: textColor, fontSize: 14, height: 1.4)),
            ),
            if (q.isAnswered && isCorrect)
              const Icon(Icons.check_circle_rounded, color: Color(0xFF00C896), size: 20),
            if (q.isAnswered && isSelected && !isCorrect)
              const Icon(Icons.cancel_rounded, color: Color(0xFFFF5252), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildExplanation(QuizQuestion q) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF00C896).withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF00C896).withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_rounded, color: Color(0xFF00C896), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(q.explanation,
                style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5)),
          ),
        ],
      ),
    );
  }

  // ── Review ─────────────────────────────────────────────────────────────────

  Widget _buildReview() {
    final percent = (_score / _questions.length * 100).round();
    final isGreat = percent >= 70;
    final color = percent >= 70 ? const Color(0xFF00C896) : const Color(0xFFFF5252);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.15),
              border: Border.all(color: color, width: 3),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$percent%',
                    style: TextStyle(
                        color: color, fontSize: 28, fontWeight: FontWeight.w800)),
                Text('Score', style: TextStyle(color: color.withOpacity(0.7), fontSize: 12)),
              ],
            ),
          ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
          const SizedBox(height: 24),
          Text(
            isGreat ? '🎉 Excellent work!' : '📚 Keep practising!',
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text('$_score/${_questions.length} correct on $_topic',
              style: const TextStyle(color: Colors.white54, fontSize: 14)),
          const SizedBox(height: 32),
          // Per-question breakdown
          ..._questions.asMap().map((i, q) => MapEntry(i, _buildReviewTile(q, i + 1))).values,
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => setState(() {
              _state = QuizState.setup;
              _questions = [];
            }),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Start New Quiz'),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewTile(QuizQuestion q, int num) {
    final correct = q.isCorrect;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: (correct ? const Color(0xFF00C896) : const Color(0xFFFF5252)).withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (correct ? const Color(0xFF00C896) : const Color(0xFFFF5252)).withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(correct ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: correct ? const Color(0xFF00C896) : const Color(0xFFFF5252), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text('$num. ${q.question}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    ).animate(delay: Duration(milliseconds: num * 50)).fadeIn().slideX(begin: 0.1);
  }
}

extension StringExt on String {
  String capitalize() => isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}

// EdgeClass AI — Teacher Dashboard Screen
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/message.dart';
import '../services/api_service.dart';
import 'quiz_screen.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});
  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  final _api = ApiService();
  bool _loading = true;
  List<StudentProgress> _students = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final data = await _api.getAllProgress();
      final list = (data['students'] as List<dynamic>? ?? [])
          .map((s) => StudentProgress.fromJson(s))
          .toList();
      setState(() {
        _students = list;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Teacher Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF)))
          : _error != null
              ? _buildError()
              : _students.isEmpty
                  ? _buildEmpty()
                  : _buildDashboard(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 48),
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.white60)),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: _loadData, child: const Text('Retry')),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.people_outlined, color: Colors.white38, size: 64),
          const SizedBox(height: 16),
          const Text('No student data yet.',
              style: TextStyle(color: Colors.white54, fontSize: 16)),
          const SizedBox(height: 8),
          const Text('Students will appear here once they start learning.',
              style: TextStyle(color: Colors.white30, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    // Aggregate weak topics across all students
    final Map<String, int> weakTopicCounts = {};
    for (final s in _students) {
      for (final t in s.weakTopics) {
        weakTopicCounts[t] = (weakTopicCounts[t] ?? 0) + 1;
      }
    }
    final sortedWeak = weakTopicCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryCards(),
          const SizedBox(height: 24),
          if (sortedWeak.isNotEmpty) ...[
            _buildSectionTitle('⚠️ Weak Topics (class-wide)'),
            const SizedBox(height: 12),
            _buildWeakTopicsChart(sortedWeak.take(5).toList()),
            const SizedBox(height: 24),
          ],
          _buildSectionTitle('👨‍🎓 Student Progress'),
          const SizedBox(height: 12),
          ..._students.asMap().map((i, s) =>
              MapEntry(i, _buildStudentCard(s, i))).values,
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    final totalSessions = _students.fold(0, (sum, s) => sum + s.totalSessions);
    final avgTopics = _students.isEmpty
        ? 0
        : _students.fold(0, (sum, s) => sum + s.topics.length) ~/ _students.length;

    return Row(
      children: [
        Expanded(child: _buildStatCard('Students', '${_students.length}', Icons.people_rounded, const Color(0xFF6C63FF))),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard('Sessions', '$totalSessions', Icons.chat_rounded, const Color(0xFF00C896))),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard('Avg Topics', '$avgTopics', Icons.book_rounded, const Color(0xFFFFB74D))),
      ],
    ).animate().fadeIn();
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title,
        style: const TextStyle(
            color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700));
  }

  Widget _buildWeakTopicsChart(List<MapEntry<String, int>> topics) {
    return Container(
      height: 160,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: BarChart(
        BarChartData(
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, m) {
                  final i = v.toInt();
                  if (i >= 0 && i < topics.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        topics[i].key.length > 8
                            ? '${topics[i].key.substring(0, 7)}.'
                            : topics[i].key,
                        style: const TextStyle(fontSize: 9, color: Colors.white54),
                      ),
                    );
                  }
                  return const SizedBox();
                },
              ),
            ),
          ),
          barGroups: topics.asMap().map((i, e) => MapEntry(i, BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: e.value.toDouble(),
                color: const Color(0xFFFF5252),
                width: 20,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ],
          ))).values.toList(),
        ),
      ),
    );
  }

  Widget _buildStudentCard(StudentProgress student, int index) {
    final avgScore = student.topics.isEmpty
        ? 0.0
        : student.topics.fold(0.0, (s, t) => s + t.avgScore) / student.topics.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF6C63FF).withOpacity(0.2),
          child: Text(
            student.studentId.substring(0, 1).toUpperCase(),
            style: const TextStyle(color: Color(0xFF6C63FF), fontWeight: FontWeight.w700),
          ),
        ),
        title: Text(student.studentId,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        subtitle: Row(
          children: [
            Text('${student.totalSessions} sessions',
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
            if (student.weakTopics.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('${student.weakTopics.length} weak',
                    style: const TextStyle(color: Colors.red, fontSize: 10)),
              ),
            ],
          ],
        ),
        trailing: Text(
          '${avgScore.toStringAsFixed(0)}%',
          style: TextStyle(
            color: avgScore >= 70 ? const Color(0xFF00C896) : const Color(0xFFFF5252),
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (student.weakTopics.isNotEmpty) ...[
                  const Text('Weak Topics:',
                      style: TextStyle(color: Colors.white54, fontSize: 12)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: student.weakTopics
                      .map((t) => _weakTopicChip(t)).toList()),
                  const SizedBox(height: 12),
                ],
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const QuizScreen(),
                  )),
                  icon: const Icon(Icons.quiz_rounded, size: 16),
                  label: const Text('Generate Quiz'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00C896),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate(delay: Duration(milliseconds: index * 60)).fadeIn().slideY(begin: 0.1);
  }

  Widget _weakTopicChip(String topic) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Text(topic, style: const TextStyle(color: Colors.red, fontSize: 11)),
    );
  }
}

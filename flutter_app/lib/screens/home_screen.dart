// EdgeClass AI — Home Screen
// App landing page with navigation cards.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import 'chat_screen.dart';
import 'voice_screen.dart';
import 'camera_screen.dart';
import 'quiz_screen.dart';
import 'teacher_dashboard.dart';
import 'qr_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _api = ApiService();
  bool _isOnline = false;
  String _language = 'en';

  @override
  void initState() {
    super.initState();
    _checkHealth();
  }

  Future<void> _checkHealth() async {
    final health = await _api.checkHealth();
    if (mounted) {
      setState(() => _isOnline = health['status'] == 'ok');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 8),
                _buildHeroBanner(),
                const SizedBox(height: 28),
                _buildSectionTitle('Learning Tools'),
                const SizedBox(height: 14),
                _buildFeatureGrid(),
                const SizedBox(height: 28),
                _buildSectionTitle('Classroom'),
                const SizedBox(height: 14),
                _buildClassroomRow(),
                const SizedBox(height: 28),
                _buildStatusCard(),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      floating: true,
      backgroundColor: const Color(0xFF0F0F1A),
      expandedHeight: 0,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF00C896)],
              ),
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Text(
            'EdgeClass AI',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              foreground: Paint()
                ..shader = const LinearGradient(
                  colors: [Color(0xFF6C63FF), Color(0xFF00C896)],
                ).createShader(const Rect.fromLTWH(0, 0, 200, 40)),
            ),
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _isOnline
                ? const Color(0xFF00C896).withOpacity(0.2)
                : Colors.red.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isOnline ? const Color(0xFF00C896) : Colors.red,
              width: 0.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isOnline ? const Color(0xFF00C896) : Colors.red,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                _isOnline ? 'AI Online' : 'Offline',
                style: TextStyle(
                  fontSize: 11,
                  color: _isOnline ? const Color(0xFF00C896) : Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _checkHealth,
          icon: const Icon(Icons.refresh_rounded, size: 20),
        ),
      ],
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1A3E), Color(0xFF0F2027)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6C63FF).withOpacity(0.2),
            blurRadius: 30,
            spreadRadius: -5,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Learn Smarter,\nAnywhere.',
                      style: GoogleFonts.inter(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'AI-powered tutoring offline.\nSpeak, ask, learn — in English or Kiswahili.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white60,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6C63FF), Color(0xFF00C896)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6C63FF).withOpacity(0.5),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: const Icon(Icons.school_rounded, color: Colors.white, size: 32),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => _navigate(const VoiceScreen()),
            icon: const Icon(Icons.mic_rounded, size: 18),
            label: const Text('Start Learning Now'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.1);
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    );
  }

  Widget _buildFeatureGrid() {
    final features = [
      _FeatureCard(
        icon: Icons.chat_bubble_rounded,
        title: 'AI Tutor',
        subtitle: 'Ask anything',
        gradient: [const Color(0xFF6C63FF), const Color(0xFF9C88FF)],
        onTap: () => _navigate(const ChatScreen()),
      ),
      _FeatureCard(
        icon: Icons.mic_rounded,
        title: 'Voice Chat',
        subtitle: 'Speak & listen',
        gradient: [const Color(0xFF00C896), const Color(0xFF00A876)],
        onTap: () => _navigate(const VoiceScreen()),
      ),
      _FeatureCard(
        icon: Icons.camera_alt_rounded,
        title: 'Scan Question',
        subtitle: 'Photo → Answer',
        gradient: [const Color(0xFFFF6B6B), const Color(0xFFFF8E53)],
        onTap: () => _navigate(const CameraScreen()),
      ),
      _FeatureCard(
        icon: Icons.quiz_rounded,
        title: 'Practice Quiz',
        subtitle: 'Test yourself',
        gradient: [const Color(0xFF4ECDC4), const Color(0xFF44A08D)],
        onTap: () => _navigate(const QuizScreen()),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.3,
      ),
      itemCount: features.length,
      itemBuilder: (context, i) => features[i]
          .animate(delay: Duration(milliseconds: i * 80))
          .fadeIn()
          .slideY(begin: 0.2),
    );
  }

  Widget _buildClassroomRow() {
    return Row(
      children: [
        Expanded(
          child: _buildClassroomCard(
            icon: Icons.dashboard_rounded,
            title: 'Teacher Dashboard',
            subtitle: 'View student progress',
            color: const Color(0xFFFFB74D),
            onTap: () => _navigate(const TeacherDashboard()),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _buildClassroomCard(
            icon: Icons.qr_code_scanner_rounded,
            title: 'QR Classroom',
            subtitle: 'Join or create session',
            color: const Color(0xFF4FC3F7),
            onTap: () => _navigate(const QrScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildClassroomCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 10),
            Text(title,
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14)),
            Text(subtitle,
                style: const TextStyle(color: Colors.white54, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: Colors.white38, size: 18),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'EdgeClass AI works fully offline after setup. No internet needed for learning.',
              style: TextStyle(fontSize: 12, color: Colors.white54, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  void _navigate(Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> gradient;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [gradient[0].withOpacity(0.15), gradient[1].withOpacity(0.08)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: gradient[0].withOpacity(0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: gradient),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: gradient[0].withOpacity(0.4),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15)),
                Text(subtitle,
                    style: const TextStyle(color: Colors.white54, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

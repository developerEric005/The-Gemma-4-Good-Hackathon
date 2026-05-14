// EdgeClass AI — Chat Screen
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import '../models/message.dart';
import '../services/api_service.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/language_toggle.dart';
import 'voice_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _api = ApiService();
  final _uuid = const Uuid();

  final List<Message> _messages = [];
  String _language = 'en';
  bool _isLoading = false;
  bool _useRag = true;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _api.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _isLoading) return;
    _controller.clear();

    final userMsg = Message(
      id: _uuid.v4(),
      content: text,
      role: MessageRole.user,
      language: _language,
    );
    final loadingMsg = Message.loading();

    setState(() {
      _messages.add(userMsg);
      _messages.add(loadingMsg);
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      final response = await _api.sendChat(
        text: text,
        language: _language,
        useRag: _useRag,
      );

      final aiMsg = Message.fromJson(response, text);

      setState(() {
        _messages.remove(loadingMsg);
        _messages.add(aiMsg);
        _isLoading = false;
        // Auto-update language from detection
        _language = response['language'] ?? _language;
      });
    } catch (e) {
      setState(() {
        _messages.remove(loadingMsg);
        _messages.add(Message(
          id: _uuid.v4(),
          content: 'Error: ${e.toString()}',
          role: MessageRole.assistant,
          language: _language,
        ));
        _isLoading = false;
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Tutor'),
        actions: [
          LanguageToggle(
            currentLanguage: _language,
            onChanged: (lang) => setState(() => _language = lang),
          ),
          IconButton(
            tooltip: 'Toggle RAG',
            icon: Icon(
              _useRag ? Icons.library_books_rounded : Icons.library_books_outlined,
              color: _useRag ? const Color(0xFF00C896) : Colors.white38,
            ),
            onPressed: () => setState(() => _useRag = !_useRag),
          ),
          IconButton(
            tooltip: 'Voice Mode',
            icon: const Icon(Icons.mic_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VoiceScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Welcome state
          if (_messages.isEmpty) _buildWelcomeCard(),

          // Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              itemCount: _messages.length,
              itemBuilder: (_, i) => ChatBubble(message: _messages[i]),
            ),
          ),

          // Quick suggestion chips
          if (_messages.isEmpty) _buildQuickSuggestions(),

          // Input bar
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1A3E), Color(0xFF0F2027)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF00C896)]),
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hi there! 👋',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                SizedBox(height: 4),
                Text(
                  'Ask me anything — math, science, history, or any school subject.',
                  style: TextStyle(color: Colors.white60, fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSuggestions() {
    final suggestions = _language == 'sw'
        ? ['Eleza photosynthesis', 'Hesabu 15% ya 3000', 'Nini ni DNA?', 'Historia ya Kenya']
        : ['Explain photosynthesis', 'Calculate 15% of 3000', 'What is DNA?', 'History of Kenya'];

    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: suggestions.map((s) => _buildSuggestionChip(s)).toList(),
      ),
    );
  }

  Widget _buildSuggestionChip(String text) {
    return GestureDetector(
      onTap: () => _sendMessage(text),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF6C63FF).withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF6C63FF).withOpacity(0.4)),
        ),
        child: Text(text, style: const TextStyle(fontSize: 12, color: Colors.white70)),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F1A),
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: InputDecoration(
                hintText: _language == 'sw'
                    ? 'Uliza swali lolote...'
                    : 'Ask any question...',
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _controller.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: _sendMessage,
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => _sendMessage(_controller.text),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: _controller.text.trim().isEmpty || _isLoading
                    ? const LinearGradient(colors: [Colors.grey, Colors.blueGrey])
                    : const LinearGradient(
                        colors: [Color(0xFF6C63FF), Color(0xFF00C896)],
                      ),
              ),
              child: _isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

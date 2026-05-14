// EdgeClass AI — Camera Screen
// Capture or pick an image, send to backend for OCR + AI answer.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/api_service.dart';
import '../widgets/language_toggle.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final _picker = ImagePicker();
  final _api = ApiService();

  File? _selectedImage;
  bool _isProcessing = false;
  String _extractedText = '';
  String _response = '';
  String _language = 'en';

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 90);
    if (picked == null) return;
    setState(() {
      _selectedImage = File(picked.path);
      _extractedText = '';
      _response = '';
    });
    await _submitImage();
  }

  Future<void> _submitImage() async {
    if (_selectedImage == null) return;
    setState(() => _isProcessing = true);
    try {
      final result = await _api.sendImageQuery(
        imageFile: _selectedImage!,
        language: _language,
      );
      setState(() {
        _extractedText = result['extracted_text'] ?? '';
        _response = result['response'] ?? '';
        _language = result['language'] ?? _language;
      });
    } catch (e) {
      setState(() => _response = 'Error: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Question'),
        actions: [
          LanguageToggle(
            currentLanguage: _language,
            onChanged: (l) => setState(() => _language = l),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImagePicker(),
            if (_selectedImage != null) ...[
              const SizedBox(height: 16),
              _buildSelectedImage(),
            ],
            if (_isProcessing) ...[
              const SizedBox(height: 24),
              _buildProcessing(),
            ],
            if (_extractedText.isNotEmpty && !_isProcessing) ...[
              const SizedBox(height: 20),
              _buildExtractedText(),
            ],
            if (_response.isNotEmpty && !_isProcessing) ...[
              const SizedBox(height: 16),
              _buildResponse(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Take a photo of your question',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
        const SizedBox(height: 6),
        const Text('Point your camera at a textbook, exam paper, or handwritten question',
            style: TextStyle(color: Colors.white54, fontSize: 13)),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: _buildPickerButton(
              icon: Icons.camera_alt_rounded,
              label: 'Camera',
              color: const Color(0xFF6C63FF),
              onTap: () => _pickImage(ImageSource.camera),
            )),
            const SizedBox(width: 12),
            Expanded(child: _buildPickerButton(
              icon: Icons.photo_library_rounded,
              label: 'Gallery',
              color: const Color(0xFF00C896),
              onTap: () => _pickImage(ImageSource.gallery),
            )),
          ],
        ),
      ],
    );
  }

  Widget _buildPickerButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 90,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.file(
        _selectedImage!,
        width: double.infinity,
        height: 220,
        fit: BoxFit.cover,
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.95, 0.95));
  }

  Widget _buildProcessing() {
    return Center(
      child: Column(
        children: [
          const CircularProgressIndicator(color: Color(0xFF6C63FF)),
          const SizedBox(height: 12),
          const Text('Extracting text and solving...', style: TextStyle(color: Colors.white60)),
        ],
      ),
    );
  }

  Widget _buildExtractedText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.text_fields_rounded, color: Colors.white54, size: 16),
            const SizedBox(width: 8),
            const Text('Extracted Text', style: TextStyle(color: Colors.white54, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white12),
          ),
          child: Text(_extractedText,
              style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5)),
        ),
      ],
    ).animate().fadeIn().slideY(begin: 0.1);
  }

  Widget _buildResponse() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [Color(0xFF00C896), Color(0xFF6C63FF)]),
              ),
              child: const Icon(Icons.auto_awesome, size: 12, color: Colors.white),
            ),
            const SizedBox(width: 8),
            const Text('AI Explanation', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1A1A3E), Color(0xFF0F2027)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: Text(_response,
              style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.6)),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () => setState(() {
            _selectedImage = null;
            _extractedText = '';
            _response = '';
          }),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Scan Another'),
        ),
      ],
    ).animate().fadeIn().slideY(begin: 0.1);
  }
}

# EdgeClass AI — Setup Guide

## Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| Python | 3.10+ | Backend runtime |
| Ollama | Latest | Gemma 4 inference |
| Flutter | 3.x | Mobile/desktop app |
| Tesseract OCR | 5.x | Image text extraction |
| Git | Any | Version control |

---

## Step 1: Install Ollama + Gemma 4

### Windows / Linux / macOS
```bash
# Install Ollama (visit https://ollama.ai for installer)
# Then pull Gemma 4B (2.4GB download):
ollama pull gemma3:4b

# Verify it works:
ollama run gemma3:4b "Hello, what is 2+2?"
```

**For Raspberry Pi (ARM):**
```bash
curl -fsSL https://ollama.ai/install.sh | sh
ollama pull gemma3:4b
```

---

## Step 2: Backend Setup

```bash
cd backend

# Create virtual environment
python -m venv venv
venv\Scripts\activate      # Windows
# source venv/bin/activate # Linux/Mac

# Install dependencies
pip install -r requirements.txt
```

### Install Tesseract OCR (for image scanning)
```bash
# Windows: Download from https://github.com/UB-Mannheim/tesseract/wiki
# Add to PATH after install

# Ubuntu/Raspberry Pi:
sudo apt-get install tesseract-ocr tesseract-ocr-swa

# Verify:
tesseract --version
```

---

## Step 3: Download Vosk STT Models

```bash
# Create models directory inside backend/
mkdir -p backend/models
cd backend/models

# Download English model (~50MB, fastest):
curl -L https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip -o en.zip
unzip en.zip

# (Optional) Kiswahili model — use English as fallback if unavailable
# Models directory: backend/models/vosk-model-small-en-us-0.15/
```

---

## Step 4: Start the Backend

```bash
cd backend

# Start server (auto-reloads on changes)
python main.py

# OR use the convenience script:
..\start_backend.bat

# Backend runs at: http://localhost:8000
# API docs at:     http://localhost:8000/docs
```

### First-time: Index your documents
```bash
# Put PDF textbooks in:  backend/data/documents/

# Then call:
curl -X POST http://localhost:8000/documents/index

# Check status:
curl http://localhost:8000/health
```

---

## Step 5: Flutter App Setup

```bash
cd flutter_app

# Get dependencies
flutter pub get

# Run on connected Android device:
flutter run

# Run on Windows desktop:
flutter run -d windows

# Build APK for distribution:
flutter build apk --release
```

### Configure IP Address for Physical Device

Edit `flutter_app/lib/config/api_config.dart`:
```dart
// If running on Android phone (same Wi-Fi as backend PC):
static const String baseUrl = 'http://192.168.1.100:8000';
// Replace 192.168.1.100 with your PC's local IP

// Find your IP:
# Windows: ipconfig
# Linux:   hostname -I
```

---

## Step 6: (Optional) Coqui TTS Setup

```bash
pip install TTS

# First run will auto-download the English TTS model (~100MB)
# Test:
python -c "from TTS.api import TTS; t=TTS('tts_models/en/ljspeech/tacotron2-DDC'); t.tts_to_file('Hello!', file_path='test.wav')"
```

If Coqui fails, the system falls back to **pyttsx3** (system voices):
```bash
pip install pyttsx3
```

---

## Raspberry Pi Optimizations

```bash
# Use 4-bit quantized model (smaller RAM usage):
ollama pull gemma3:4b  # Already 4-bit by default

# Increase swap space:
sudo dphys-swapfile swapoff
sudo sed -i 's/CONF_SWAPSIZE=100/CONF_SWAPSIZE=2048/' /etc/dphys-swapfile
sudo dphys-swapfile setup && sudo dphys-swapfile swapon

# Set Ollama to use less context:
# Edit backend/config.py: MAX_TOKENS = 512
```

---

## Health Check

After starting backend, visit:
```
http://localhost:8000/health
```

Expected response:
```json
{
  "status": "ok",
  "rag_chunks": 0,
  "stt_en": true,
  "stt_sw": false,
  "tts": true,
  "model": "gemma3:4b"
}
```

---

## Troubleshooting

| Issue | Fix |
|-------|-----|
| `Cannot connect to Ollama` | Run `ollama serve` first |
| `Vosk model not found` | Check path in `config.py` |
| `Flutter: Connection refused` | Check `baseUrl` in `api_config.dart` |
| `TTS error` | Install pyttsx3 as fallback |
| `OCR returns empty` | Install Tesseract + add to PATH |

# EdgeClass AI 🎓

> **Offline-first AI tutoring system powered by Gemma 4 — built for students in low-resource environments**

[![Python](https://img.shields.io/badge/Python-3.10+-blue)](https://python.org)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.111-green)](https://fastapi.tiangolo.com)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-blue)](https://flutter.dev)
[![Gemma](https://img.shields.io/badge/Gemma-4%20%28Ollama%29-orange)](https://ollama.ai)

---

## ✨ Features

| Feature | Description |
|---------|-------------|
| 🤖 **AI Tutor** | Ask any question in English or Kiswahili |
| 🎙️ **Voice Chat** | Speak → AI answers back in speech |
| 📷 **Scan Questions** | Point camera at exam paper → get solution |
| 📚 **RAG** | Load your own textbooks into AI memory |
| 🧪 **Quiz Generator** | Generate MCQ practice tests on any topic |
| 👨‍🏫 **Teacher Dashboard** | Track student progress + weak topics |
| 📱 **QR Classroom** | Join sessions over local Wi-Fi — no internet |
| 🔧 **Tool Use** | Built-in calculator & sandboxed Python runner |

---

## 🏗️ Architecture

```
[Flutter App (Android/Windows)]
     │  REST API (localhost:8000)
     ▼
[FastAPI Backend]
  ├── Gemma 4 via Ollama (local inference)
  ├── FAISS RAG Pipeline
  ├── Vosk STT (offline speech-to-text)
  ├── Coqui TTS (offline text-to-speech)
  └── SQLite database
```

---

## 🚀 Quick Start

See **[docs/setup.md](docs/setup.md)** for full installation guide.

### 1-minute start (after setup):
```bash
# Terminal 1 — Start AI backend
cd backend
python main.py

# Terminal 2 — Start Flutter app
cd flutter_app
flutter run
```

---

## 📁 Project Structure

```
edgeclass-ai/
├── backend/               FastAPI server + AI services
│   ├── main.py            Entry point
│   ├── config.py          All settings
│   ├── models/            Gemma model + schemas
│   ├── routers/           API endpoints
│   ├── services/          RAG, STT, TTS, function calling
│   └── database/          SQLite CRUD
│
├── flutter_app/           Mobile/desktop UI
│   └── lib/
│       ├── screens/       All 6 screens
│       ├── widgets/       Reusable UI components
│       └── services/      API + audio + QR services
│
└── docs/                  Setup guide + demo script
```

---

## 🌍 Language Support

- ✅ English (EN)
- ✅ Kiswahili (SW) — auto-detected

---

## 📱 Target Devices

- Android phones (API 21+)
- Windows/Linux laptops
- Raspberry Pi 4 (2GB RAM+)

---

## 📄 License

MIT — Free to use, modify, and distribute for educational purposes.

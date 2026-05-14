# EdgeClass AI — Voice Interaction Demo Script

## Demo Scenario: A Student Using EdgeClass AI

---

### Scene 1: Text Chat — Science Question

**Student opens EdgeClass AI → Taps "AI Tutor"**

Types: *"Explain photosynthesis step by step"*

**Expected AI Response:**
```
Photosynthesis is the process plants use to make food from sunlight.

Step 1: Light Absorption
  ↳ Chlorophyll in leaves captures sunlight energy.

Step 2: Water Splitting (Light Reactions)
  ↳ Water (H₂O) molecules are split.
  ↳ This releases oxygen (O₂) — what we breathe!

Step 3: Energy Storage
  ↳ Light energy is stored as ATP and NADPH.

Step 4: Carbon Fixation (Calvin Cycle)
  ↳ CO₂ from air + stored energy → glucose (sugar).

Overall equation:
  6CO₂ + 6H₂O + light → C₆H₁₂O₆ + 6O₂

🌿 Think of it like a solar-powered food factory inside each leaf!
```

---

### Scene 2: Voice Chat — Kiswahili

**Student taps "Voice Tutor" screen**
**Press-and-holds mic button → speaks:**

*"Niambie kuhusu historia ya Kenya"*
(Tell me about the history of Kenya)

**Voice pipeline executes:**
1. 🎙️ Audio recorded (WAV, 16kHz mono)
2. STT detects Kiswahili → transcribes
3. `detect_language()` returns `"sw"`
4. Gemma generates Kiswahili response
5. TTS synthesizes Kiswahili speech
6. 🔊 Audio plays automatically

**Student hears response (example):**
*"Kenya ilipata uhuru wake mnamo mwaka 1963, baada ya mapambano ya muda mrefu dhidi ya utawala wa Uingereza..."*

---

### Scene 3: Math with Calculator Tool

**Student asks:** *"Calculate the compound interest on KES 50,000 at 12% for 3 years"*

**Gemma detects math → invokes calculator tool:**
```json
{"tool": "calculator", "args": {"expression": "50000 * (1 + 0.12) ** 3"}}
```

**Tool executes:** `= 70246.4`

**AI explains:**
```
Compound Interest Calculation:

Principal: KES 50,000
Rate: 12% per year
Time: 3 years

Formula: A = P(1 + r)^t
       = 50,000 × (1.12)³
       = 50,000 × 1.404928
       = KES 70,246.40

Interest earned: KES 20,246.40
```

---

### Scene 4: Image Scan

**Student takes photo of biology textbook diagram**
**Taps "Scan Question"** → selects photo

**OCR extracts:** *"Describe the structure and function of a mitochondrion."*

**AI responds with full step-by-step explanation of mitochondria.**

---

### Scene 5: Quiz Practice

**Student navigates to "Practice Quiz"**
**Types:** *"Cell Biology"*
**Selects:** 5 questions, Medium, English

**Sample generated question:**
```
Q. Which organelle is responsible for producing ATP?

  ○ A. Nucleus
  ● B. Mitochondria   ← Student selects this
  ○ C. Ribosome
  ○ D. Golgi Apparatus

✅ Correct!
💡 Mitochondria are the "powerhouses of the cell" — 
   they produce ATP through cellular respiration.
```

**Final score:** 4/5 (80%) — "Excellent work! 🎉"

---

### Scene 6: Teacher Dashboard

**Teacher opens Dashboard → sees:**
```
Students: 15    Sessions: 47    Avg Topics: 3.2

⚠️ Weak Topics:
  Cell Biology    ████████ 8 students
  Calculus        ██████   6 students
  Osmosis         ████     4 students
```

**Teacher taps student "STD_007" → expands → clicks "Generate Quiz"**
→ Automatically opens quiz screen for Cell Biology

---

### Scene 7: QR Classroom Mode

**Teacher:**
1. Opens QR Classroom → "Generate" tab
2. Displays QR code to class projector
3. QR contains: `EDGECLASS:SESSION:TCH001:AB3X:1743700000`

**Students (each on their phone):**
1. Open QR Classroom → "Scan & Join" tab
2. Point camera at teacher's QR
3. ✅ *"Joined classroom session!"*
4. All learning happens locally over school Wi-Fi

---

## API Demo (curl)

```bash
# Text chat
curl -X POST http://localhost:8000/chat \
  -H "Content-Type: application/json" \
  -d '{"text": "What is the speed of light?", "language": "en"}'

# Kiswahili chat
curl -X POST http://localhost:8000/chat \
  -H "Content-Type: application/json" \
  -d '{"text": "Eleza kinachotokea wakati wa mvua", "language": "sw"}'

# Generate quiz
curl -X POST http://localhost:8000/quiz \
  -H "Content-Type: application/json" \
  -d '{"topic": "Newton Laws of Motion", "count": 3, "difficulty": "easy"}'

# Check health
curl http://localhost:8000/health
```

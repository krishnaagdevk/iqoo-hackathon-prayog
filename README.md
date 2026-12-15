# Prayog

**Prayog** is an offline-capable Android physics lab partner built with Flutter and Kotlin. It turns a single smartphone into a hands-on physics laboratory—measuring real physical quantities with the phone's camera and magnetometer, fitting physical laws, generating exportable PDF practical records, and explaining results in **Hindi** and **English** with a hallucination-safe AI firewall.

---

## Why Prayog? (Benefits)

- **Replaces costly lab apparatus with one phone**: Many classrooms and students lack photogates, digital timers, or Hall-effect magnetometers. Prayog uses the phone's built-in camera and 3-axis magnetometer to capture real-world measurements.
- **Bilingual voice & text (Hindi and English)**: Students can interact in Hindi (Devanagari) or English—asking questions by voice or text, hearing spoken guidance, and reading explanations in their chosen language.
- **Eyes-free experiment mode**: Full audio guidance and live swing-count feedback allow hands-free operation and improve accessibility for visually impaired learners.
- **Hallucination-safe AI (Number Firewall + Audit Log)**: When online, Google Gemini plans experiments and explains results, but a deterministic **number firewall** checks every AI sentence against the measured ledger. Any sentence containing unmeasured or fabricated numbers is blocked and recorded in the audit log.
- **Offline-first & reliable**: Camera tracking, magnetometer sampling, period/power-law fitting, uncertainty estimation, and PDF report generation work without internet. When offline (or if AI is unavailable), the app falls back to accurate, fixed-template explanations.
- **Ready-to-submit practical records**: Automatically compiles Aim, Method, Observation tables, Plots, Result, Conclusion, and AI-use disclosure into a shareable PDF in the session language.

---

## Experiments & Features

### 1. Simple Pendulum (`g`)
- Uses the phone camera (`BobTracker.kt`, `Centroid.kt`) to track a swinging coloured ball (default diameter `4.0 cm`, configurable `1–8 cm`, with one-tap colour calibration).
- Detects swings in real time, computes the period $T$, and fits $T = 2\pi\sqrt{L/g}$ across string lengths (`10–150 cm`) to determine local gravitational acceleration $g$ and identify whether ruler or timing uncertainty dominates.
- Supports **Eyes-Free Mode** and **Replay Mode** (for testing or demonstrating with saved recordings).

### 2. Magnet Near the Phone (Inverse-Cube Law)
- Uses the phone magnetometer (`FieldSensor.kt`) to measure magnetic flux density at multiple distances.
- Subtracts the Earth's background magnetic field and fits a power law ($B \propto d^n$) to verify inverse-cube decay.

### 3. Voice-First & Follow-Up Q&A
- On-device speech recognition (`speech_to_text`) with offline Hindi/English voice-pack download support (`VoicePack.kt`) and an explicit user-chosen online voice fallback.
- Text-to-speech (`flutter_tts`) feedback and an interactive follow-up question box grounded strictly in the experiment's measured data.

---

## Project Structure

- `lib/physics/` — Pendulum, period detection, magnet field fitting, power-law regression, and sanity checks.
- `lib/agent/` — Experiment planner, state machine, measurement ledger, number firewall, Hindi/English templates, and Gemini OpenAI-compatible client (`CloudLlm`).
- `lib/app/` — `LabController`, session storage, and replay recording support.
- `lib/device/` — Platform channel bridge (`Native`) and speech/TTS wrapper (`Voice`).
- `lib/ui/` — Light, high-contrast Material 3 screens (`HomeScreen`, `RunScreen`, `MagnetScreen`, `RecordsScreen`, `AuditScreen`), custom `PlotPainter`, and `AskBox`.
- `android/app/src/main/kotlin/com/prayog/lab/` — Native Android camera tracking, magnetometer, voice-pack downloader, and PDF generator (`RecordPdf.kt`).

---

## Running the App

### 1. Configure Environment
Copy `.env.example` to `.env` and fill in `LLM_API_KEY`, `LLM_BASE_URL`, and `MODEL_ID` (Google Gemini):

```powershell
Copy-Item .env.example .env
```

### 2. Run on a Connected Android Phone
You can use the helper script [run_mobile.ps1](run_mobile.ps1) (supports USB debugging or wireless ADB over a shared hotspot):

```powershell
.\run_mobile.ps1                # Run on connected USB or wireless ADB device
.\run_mobile.ps1 -Wireless      # Switch USB device to wireless ADB (port 5555) and run
.\run_mobile.ps1 -Ip <PHONE_IP> # Connect to a specific hotspot IP and run
```

Or run Flutter directly:

```powershell
flutter run --dart-define-from-file=.env
flutter build apk --release --dart-define-from-file=.env
dart run tool/ai_check.dart            # Verify .env AI settings from your computer
```

> **Security note**: `.env` is never committed. An APK built with `--dart-define-from-file=.env` embeds the API key inside the binary; use a separate restricted key for demos/events, never publish that APK publicly, and revoke the key afterward. Building without `.env` produces a public-safe APK that uses fixed offline explanations.

---

## Tests

```powershell
flutter analyze
flutter test
cd android; ./gradlew :app:testDebugUnitTest
```

Real-phone verification notes and results are tracked in [docs/results.md](docs/results.md) and [docs/verification.md](docs/verification.md).

---

## Privacy & Known Limits

- **Privacy**: Camera frames and on-device speech recognition stay on the phone. Only question text and measured numbers are sent to Google Gemini when online. If the offline voice pack is missing, the app offers to download it; online voice recognition is used only if explicitly selected by the user.
- **Known limits**:
  - AI planning and Q&A require internet (measuring and fixed explanations work offline).
  - Pendulum tracking works best with a solid, brightly coloured ball on a plain contrasting background.
  - Replay mode requires saved recordings in `assets/replay/` (or created via long-pressing the audit icon after a run).

---

## Licences and Prior Art

Dependencies are MIT, BSD, or Apache-2.0. Prior art: *phyphox* and *Vernier Video Physics* (no code from either is used).

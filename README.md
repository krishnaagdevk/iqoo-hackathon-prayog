# Prayog

Offline physics lab partner for one Android phone: pendulum (g), magnet (inverse-cube), Hindi/English voice,
eyes-free mode, number firewall and audit log.

## Run

Copy `.env.example` to `.env` and fill in `LLM_API_KEY` and `MODEL_ID` (Google Gemini).

    flutter run --dart-define-from-file=.env
    flutter build apk --release --dart-define-from-file=.env
    dart run tool/ai_check.dart            # checks the .env settings from this computer

`.env` is never committed. An APK built with `.env` contains the key and it can be extracted: use a separate
restricted key, never publish that APK, and delete the key after the event. To share an APK publicly, build
without `.env`; it runs with fixed explanations.

Measuring works without internet. When online, the student's question and the measured numbers are sent to
Google Gemini. Camera images and voice recognition stay on the phone.

## Tests

    flutter analyze
    flutter test
    cd android && ./gradlew :app:testDebugUnitTest

Real-phone results are in [docs/results.md](docs/results.md). Until they are filled in, treat accuracy, voice, magnet,
eyes-free and heat as unproven.

## Known limits

- The AI (Gemini) needs internet. Without it, measuring and fixed explanations still work.
- Measuring needs a solid bright ball of known diameter on a dark background. Default ball size is 4.0 cm.
- Hindi sentences have not been reviewed by a Hindi speaker yet.
- The replay button shows nothing until real recordings are added to `assets/replay/`.

## Privacy

Question text and the measured numbers are sent to Google Gemini when online. Camera images and voice recognition
stay on the phone (speech recognition is requested on-device). If the offline voice pack is missing, the app offers to
download it; online voice (Google hears the audio) is used only if the person taps that choice, and the screen says so.

## Licences and prior art

Dependencies are MIT, BSD or Apache-2.0. Prior art: phyphox and Vernier Video Physics. No code from either is used.

## How it was built

Written with AI coding assistance (Claude). Disclose this if the competition rules ask.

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

    flutter test
    cd android && ./gradlew :app:testDebugUnitTest

## Not yet proven or built

- No accuracy, voice, magnet, eyes-free or heat result measured on a real phone.

Prior art: phyphox and Vernier Video Physics. No code from either is used.

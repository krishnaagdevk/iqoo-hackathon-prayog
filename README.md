# Prayog

Offline physics lab partner for one Android phone: pendulum (g), magnet (inverse-cube), Hindi/English voice,
eyes-free mode, number firewall and audit log.

## Run

    flutter run --dart-define-from-file=.env     # test build, cloud model
    flutter build apk --release                  # offline build, no INTERNET permission
    bash tool/check_apk.sh build/app/outputs/flutter-apk/app-release.apk

`.env` (never committed): `LLM_API_KEY`, `LLM_BASE_URL` (full chat URL), `MODEL_ID`; the `OLLAMA_*` names also work. The key is compiled into test APKs; do not
share them. Without `.env` the app loads `gemma-4-E2B-it.litertlm` from
`/sdcard/Android/data/com.prayog.lab/files/`, and uses fixed sentences if it is absent.

## Tests

    flutter test
    cd android && ./gradlew :app:testDebugUnitTest

## Not yet proven or built

- No accuracy, voice, magnet, eyes-free or heat result measured on a real phone.
- On-device Gemma has never been run.
- Not built: replay tests on real recordings, "replay a run" button, 40-question model eval, screen tests,
  model push script.

Prior art: phyphox and Vernier Video Physics. No code from either is used.

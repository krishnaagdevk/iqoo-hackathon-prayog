# Measured results

Nothing below has been measured on a real phone yet. Fill each row from a real run and keep failures in the table.
The thresholds come from `docs/superpowers/plans/2026-12-15-prayog-finish-with-gemini.md`.

| Gate | Threshold | Result | Date | Phone |
|---|---|---|---|---|
| Camera frame rate | report only (T2x: 30 expected; iQOO 16: 60 expected) | not measured | | |
| g on 3 live runs in a row | each within ±2% of 9.79 (9.59 to 9.99) | not measured | | |
| Real recordings (10 runs) | all ok and g within 2% | not recorded | | |
| End of measuring to first speech | under 2 s, 5 times | not measured | | |
| Time to first AI sentence | report only | not measured | | |
| Frame to tone update (median) | under 50 ms, excludes speaker delay | not measured | | |
| Vibration effect on period | mean T differs by 0.5% or less | not measured | | |
| Hindi speech recognition offline | 4 of 5 questions usable | not measured | | |
| Magnet exponent | between -2.7 and -3.3 in 2 of 3 tries | not measured | | |
| Failure drill: airplane, Wi-Fi without internet, wrong key, wrong model | each reaches a saved record with the right sentence | not measured | | |
| Gemini on 40 questions | at least 36 | not measured (keywords alone: 34/40, measured by unit test) | | |
| 30-minute soak | heat at most moderate, memory 600 MB or less, no crash | not measured | | |
| Blind tester session | notes and one quote | not done | | |

The 40 questions in `test/agent/questions.json` were written by the developer. Six are paraphrases without keywords, so the keyword fallback does not score 40/40. Treat the Gemini score as one signal, not proof.

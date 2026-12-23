# Dual N-Back

Offline-first Dual N-Back trainer for Android and iOS (Flutter, Material 3, Riverpod, Hive).

## Setup

Needs Flutter 3.27 or newer. The platform folders are not in the zip, so generate them once:

```bash
cd dual_n_back
flutter create . --platforms=android,ios --project-name dual_n_back --org com.example
dart run tool/setup_platforms.dart   # Android notification + TTS settings
flutter pub get
flutter analyze
flutter test
flutter run
```

`flutter create .` adds only what is missing; it keeps `lib/`, `test/` and `pubspec.yaml`.

## Build status

Checked with Dart 3.14.5: the game engine, scoring, trial timer, settings and history
logic run and pass their tests, and every Dart file parses.

**Not checked:** the Flutter UI and plugin calls have never been compiled, because the
Flutter SDK and pub.dev were unavailable where this was written. `widget_test.dart` has
not been run. Expect to fix a few errors on the first `flutter analyze`.

Several plugins are pinned to earlier major versions whose APIs the code targets
(riverpod 2, flutter_local_notifications 19, flutter_timezone 4, share_plus 10). If the
Android build fails inside a plugin on a very new Flutter, upgrade that plugin and adjust
its one call site.

## How scoring works

| Measure | Definition |
|---|---|
| Accuracy | hits / (hits + misses + false alarms). Never pressing scores 0%. |
| Overall accuracy | The same formula with both streams pooled. |
| d' | z(hit rate) - z(false-alarm rate), with +0.5 / +1 correction; average of both streams. |

The first N trials of a block are warm-up and are not scored.

**Level rules:** up at 80% or more, down at 50% or less (both adjustable). This is not the
exact rule in Jaeggi et al. (2008), which went up on fewer than 3 errors per modality and
down on more than 5.

**Block design:** 20 + N trials with 4 position-only, 4 sound-only and 2 dual matches.
Lures (N-1 or N+1 repeats) make up 0 / 10 / 20 / 30% of each stream's non-match trials.

## Behaviour worth knowing

- Settings changes apply from the next session.
- Resuming after a pause replays the interrupted trial.
- With feedback set to Hidden, error sounds and error vibration are silent too.
- The reminder uses an inexact alarm, so Android may deliver it a few minutes late.
- JSON export is a full copy of the history. The app has no import screen.
- "Animations" covers the game, progress ring, charts and page transitions; built-in
  Material switches and dialogs keep their own motion.

## Layout

```
lib/core/            theme, audio, storage, notifications, providers
lib/features/game/   engine (pure Dart), screens, widgets
lib/features/history/  domain (pure Dart), dashboard, history, export
lib/features/settings/ settings model and screen
assets/audio/        spoken letters (eSpeak NG) and UI sounds
```

To use recorded voices, replace the WAV files in `assets/audio/` using the same names.

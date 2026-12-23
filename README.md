# Dual N-Back
 
An offline-first working-memory training game built with Flutter.
 
Watch the grid and listen to the letters. Tap **Position** if the square matches the one N turns ago, **Sound** if the letter does, or both for a dual match.
 
## Features
 
- N levels 1 to 10, with automatic, confirm-first or manual progression
- Adjustable pace, session length, lure frequency and grid size
- Daily goals, streaks and reminders
- XP, ranks, achievements and personal bests
- Progress charts, session history and JSON/CSV export
- Dark and light themes with five accent colours
 
## Getting started
 
Requires Flutter 3.27 or later.
 
```bash
git clone https://github.com/deVamshi/dual-n-back.git
cd dual-n-back
flutter pub get
flutter run
```
 
Run the checks with:
 
```bash
flutter analyze
flutter test
```
 
## Project structure
 
```
lib/
  core/       theme, audio, storage, notifications, shared widgets
  features/
    game/     engine, screens and widgets
    history/  records, stats, charts and export
    home/
    progress/ XP, ranks and achievements
    settings/
assets/audio/ sound files
```
 
Daily reminders work on Android and iOS only.
 

# DeBunk

**Attendance. But smarter.**

A proactive Flutter attendance tracker published on Google Play (formerly **BunkMate**). It calculates exactly how many classes you can safely skip or need to attend, backed by smart notifications, GPA tools, and local-first Hive storage.

Download: [Google Play Store](https://play.google.com/store/apps/details?id=com.themadbrogrammers.bunkmate)

---

## Features

- **Safe-Skip & Recovery Math** — Instant targets per subject before entering the danger zone
- **Spreadsheet Import (`excel` + `file_picker`)** — Parse attendance schedules directly from files
- **Smart Background Alerts** — `workmanager` + `flutter_local_notifications` with timezone awareness
- **Visual Analytics** — Charts via `fl_chart`, animated modals (`lottie`), and dynamic themes
- **Offline-First Persistence** — Fast local storage with Hive & `shared_preferences`
- **Firebase Remote Config** — Dynamic updates without forcing app reinstalls

---

## Tech Stack

- **Flutter / Dart** (`provider`, `hive`, `fl_chart`, `workmanager`, `lottie`)
- **Firebase** (`firebase_core`, `firebase_remote_config`)

---

## Run Locally

```bash
flutter pub get
flutter run
```

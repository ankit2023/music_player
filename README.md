# 🎵 Music Player

<p align="center">
  <img src="feature_design/feature_graphics.png" alt="Music Player Banner" width="100%" />
</p>

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.music_player.music_player">
    <img src="https://img.shields.io/badge/Google_Play-Get_it_on_Play_Store-682bd7?style=for-the-badge&logo=google-play&logoColor=white" alt="Google Play" />
  </a>
  <img src="https://img.shields.io/badge/Flutter-3.47.6-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.13.3-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Platform" />
  <img src="https://img.shields.io/badge/Version-2.3.0-blueviolet?style=for-the-badge" alt="Version" />
</p>

---

## 📖 Overview

**Music Player** is a modern, lightweight, and high-performance offline audio player for Android. Designed exclusively for your on-device music library, it combines sleek aesthetics, instant playback, an interactive home screen widget, and intuitive playlist management without unwanted online bloat.

---

## ✨ Features

- 🎧 **Offline System Audio Playback**: High-speed discovery and indexing of all local audio files via direct Android MediaStore queries.
- 📱 **Interactive Home Screen Widget**: Sleek 4x1 home widget with responsive play/pause, previous/next controls, and cold-start state persistence.
- 🔄 **External Intent Audio Support**: Open and play audio files seamlessly directly from your Android file manager or third-party applications.
- 🎛️ **Background Playback & Lock Screen Controls**: Seamless audio service integration powered by `just_audio` and `audio_service` with persistent media notification controls.
- 📑 **Smart Playlist & Favorites Management**: Create custom playlists, mark favorite tracks, and organize your music library with lightning-fast offline Hive storage.
- 🎨 **Modern Dark UI & Fluid Animations**: Responsive UI built with `flutter_screenutil`, smooth micro-interactions, shimmer loading effects, and slidable list controls.
- ⚡ **Optimized Architecture**: State management driven by BLoC/Cubit, service location with GetIt, functional exception handling with fpdart, and declarative routing via GoRouter.

---

## 📸 Screenshots

<p align="center">
  <img src="feature_design/1.png" width="23%" />
  <img src="feature_design/2.png" width="23%" />
  <img src="feature_design/3.png" width="23%" />
  <img src="feature_design/4.png" width="23%" />
</p>
<p align="center">
  <img src="feature_design/5.png" width="23%" />
  <img src="feature_design/6.png" width="23%" />
  <img src="feature_design/7.png" width="23%" />
  <img src="feature_design/8.png" width="23%" />
</p>

---

## 🛠️ Tech Stack & Libraries

| Category | Technology / Package |
|---|---|
| **Framework** | [Flutter](https://flutter.dev) (Dart SDK `^3.13.3`, FVM supported) |
| **State Management** | [flutter_bloc](https://pub.dev/packages/flutter_bloc) & [equatable](https://pub.dev/packages/equatable) |
| **Audio Engine** | [just_audio](https://pub.dev/packages/just_audio) & [audio_service](https://pub.dev/packages/audio_service) |
| **Routing** | [go_router](https://pub.dev/packages/go_router) |
| **Dependency Injection** | [get_it](https://pub.dev/packages/get_it) |
| **Local Storage** | [hive](https://pub.dev/packages/hive) & [shared_preferences](https://pub.dev/packages/shared_preferences) |
| **Functional Programming**| [fpdart](https://pub.dev/packages/fpdart) |
| **UI & Styling** | [flutter_screenutil](https://pub.dev/packages/flutter_screenutil), [shimmer](https://pub.dev/packages/shimmer), [flutter_slidable](https://pub.dev/packages/flutter_slidable), [google_fonts](https://pub.dev/packages/google_fonts) |
| **Monetization** | [google_mobile_ads](https://pub.dev/packages/google_mobile_ads) (Optimized banner caching & rate-limiting) |
| **Platform Integration** | Custom Kotlin Platform Channels (MediaStore indexing & App Widget) |

---

## 📂 Project Architecture

```
lib/
├── config/             # App routing, themes, and design tokens
│   ├── routes/         # GoRouter configuration & routes
│   └── theme/          # App theme definitions
├── core/               # Shared utilities, services, and native bridges
│   ├── ads/            # Banner & interstitial ad management
│   ├── constants/      # App-wide constants
│   ├── enums/          # Shared enums
│   ├── layout/         # Responsive layout utilities
│   ├── native/         # Native platform channel method handlers
│   ├── services/       # Ad and audio platform services
│   ├── utils/          # Dependency injection (GetIt) and helpers
│   └── widgets/        # Reusable core UI components
├── data/               # Data layer (models, repositories, services)
│   ├── models/         # Audio, playlist, and state models
│   ├── repositories/   # Audio & playlist repository implementations
│   └── services/       # Storage and database service layer
├── logic/              # Business logic & state management
│   ├── audio/          # Audio playback & library Cubits
│   ├── playlist/       # Playlist & favorites Cubits
│   └── theme/          # Theme switching Cubit
├── screens/            # Application presentation layer
│   ├── home/           # Main screen, song library, search & player bar
│   ├── onboarding/     # First-time user onboarding
│   ├── permission/     # Audio & storage permission handling
│   ├── playlist/       # Playlist detail and creator views
│   ├── saved/          # Favorites and saved songs screen
│   ├── settings/       # App preferences & settings
│   └── song_details/   # Full-screen player & track details
└── main.dart           # App entry point & initialization
```

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://flutter.dev/docs/get-started/install) (`>= 3.13.3`) or [FVM](https://fvm.app/)
- [Android Studio](https://developer.android.com/studio) / Android SDK (API 34+)
- JDK 17+

### Installation & Run

1. **Clone the repository:**
   ```bash
   git clone https://github.com/ankitxo/music_player.git
   cd music_player
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   # Or with FVM:
   # fvm flutter pub get
   ```

3. **Run on an Android device or emulator:**
   ```bash
   flutter run
   # Or with FVM:
   # fvm flutter run
   ```

4. **Build release APK / App Bundle:**
   ```bash
   flutter build apk --release
   # or
   flutter build appbundle --release
   ```

---

## 🔒 Permissions

The app strictly requires minimal permissions necessary to read and play audio:
- `READ_MEDIA_AUDIO` (Android 13+) / `READ_EXTERNAL_STORAGE` (Android 12 and below): To discover audio files stored on device.
- `FOREGROUND_SERVICE` & `FOREGROUND_SERVICE_MEDIA_PLAYBACK`: To support uninterrupted background audio playback and notification controls.
- `POST_NOTIFICATIONS`: To display the playback media controller in the Android notification drawer.

---

## 📥 Download

Get the latest release directly from the Google Play Store:

[![Download APK](https://img.shields.io/badge/Download_on_Google_Play-682bd7?style=for-the-badge&logo=google-play&logoColor=white)](https://play.google.com/store/apps/details?id=com.music_player.music_player)

---

## 📄 License

This project is maintained by [ankitxo](https://github.com/ankitxo). All rights reserved.

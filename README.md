# SafeNote

> **Platform:** Android & Web (Flutter, Material 3)  
> **Package ID:** `com.example.safenote`  
> **Version:** `1.0.0+1`  
> **Theme:** Modern Blue-White (with Light / Dark / System modes)

---

## Description

SafeNote is a modern, offline-first incident reporting and safety tracking application built with Flutter and Material 3. Designed for fast, calm, and secure note and incident documentation, it guides users from a branded splash and onboarding experience through local account authentication into a clean 4-tab workspace (**Home**, **Reports**, **Add**, **Profile**). Users can log incidents with categories, priority levels, automatic date/time stamping, GPS or manual location, camera/gallery photos, and anonymous reporting. All records are encrypted locally with SHA-256 CTR + HMAC-SHA256 (Encrypt-then-MAC) integrity verification, searchable and filterable across four dimensions, visualized through vector analytics charts, and exportable as PDF 1.4 reports.

---

## Key Features

- **Branding & Theme:** Custom SafeNote logo, Android/Web launcher icons, and cohesive blue-white Material 3 light/dark/system themes.
- **Launch Flow:** Animated **Splash Screen**, 3-slide persistent **Onboarding**, secure salted SHA-256 **Login**, and **Registration (Signup)** with live password strength meter.
- **Incident Dashboard (Home):** Live **Total**, **Pending**, **In Progress**, and **Resolved** KPI cards with tap-to-filter, resolution progress bar, critical alert banner, quick search, and unread notifications badge.
- **Bottom Navigation:** Clean 4-tab navigation across **Home**, **Reports**, **Add**, and **Profile**.
- **Comprehensive Incident Reporting:** Categories (**Accident**, **Security**, **Technical**, **Workplace**, **Safety**, **Access**, **Compliance**, **Other** with custom label), severities (**Low**, **Medium**, **High**, **Critical**), **auto-recorded Date & Time**, **manual + GPS location** (`geolocator`), **camera/gallery photo attachments** (`image_picker`), and **anonymous reporting**.
- **Secure Local Database:** Offline-first `IncidentDatabase` using pure-Dart Encrypt-then-MAC encryption (random 256-bit key + 16-byte nonce per write + HMAC-SHA256 tamper verification).
- **Organized List, Details, Edit & Delete:** Priority-accented `IncidentCard`, full-page `IncidentDetailsScreen` with status tracker stepper, audit timeline, full-screen photo viewer, clipboard copy, edit mode, and delete with **Undo**.
- **Search & Multi-Filter:** Multi-word keyword search across all fields plus **Category**, **Date Range**, **Severity**, and **Status** filters with sorting.
- **Notifications Center:** Persistent in-app alerts for new, critical, updated, status-changed, and deleted reports with unread badge and toggle preference.
- **Analytics & Charts:** Pure-Flutter `CustomPainter` **Status Donut**, **7-Day Trend Line**, **Priority Column**, and **Category Bar** charts.
- **PDF Export:** Zero-dependency pure-Dart **PDF 1.4** single-incident and multi-page summary report generator.
- **Profile & Settings:** Profile editing, saved Dark/Light/System mode, notification alerts toggle, database status card, splash/onboarding replay, and confirmed **Log Out**.

---

## Technology Used

| Category | Technology / Tool |
|---|---|
| **Framework & Language** | Flutter, Dart (`^3.14.3`) |
| **UI & Design** | Material 3 (`material_ui: ^1.14.0`), custom blue-white light/dark themes |
| **Local Storage & Security** | `shared_preferences: ^2.5.3`, pure-Dart SHA-256 CTR + HMAC-SHA256 (`CryptoUtils`) |
| **Device APIs** | `image_picker: ^1.1.2`, `geolocator: ^13.0.2` |
| **Charts & PDF** | Custom Flutter `CustomPainter` charts & pure-Dart PDF 1.4 generator |
| **Testing** | `flutter_test` (`test/widget_test.dart`) |

---

## Project Structure

```text
.
├── Source-Code/
│   ├── lib/
│   │   ├── models/       # Incident, Category, Filter, UserProfile, AppNotification
│   │   ├── screens/      # Splash, Onboarding, Login, Signup, Home, Reports, Add, Details, Analytics, Notifications, Profile
│   │   ├── services/     # AuthService, IncidentDatabase, IncidentService, PhotoService, LocationService, NotificationService, PdfReportService, AppPreferences
│   │   ├── theme/        # AppTheme (Blue-White light & navy dark Material 3)
│   │   ├── utils/        # CryptoUtils, DateTimeUtils, IncidentSearch
│   │   └── widgets/      # SafeNoteLogo, IncidentCard, StatusTrackerStepper, AnalyticsCharts, PhotoAttachmentSection, PdfExportSheet, etc.
│   ├── android/          # Android Gradle config, icons, splash colors, CAMERA & LOCATION permissions
│   ├── web/              # Web manifest, title, icons
│   └── test/             # Unit and widget tests
├── apk/                  # Output folder for compiled release APK
├── assets/               # App icon (icon.png) & screenshots
└── README.md             # Project overview & build guide
```

---

## Build & Install Android APK

Run these commands on a machine with **Flutter SDK**, **Java JDK 17**, and the **Android SDK** installed:

```powershell
cd Source-Code
flutter pub get
flutter analyze
flutter test
flutter build apk --release
Copy-Item build\app\outputs\flutter-apk\app-release.apk ..\apk\SafeNote-1.0.0.apk
```

For a smaller per-device APK:
```powershell
flutter build apk --release --split-per-abi
```

The generated installable APK will be saved at `apk/SafeNote-1.0.0.apk` (and `Source-Code/build/app/outputs/flutter-apk/app-release.apk`).
To create a public download link, upload `apk/SafeNote-1.0.0.apk` as a **GitHub Release** asset on `https://github.com/tharaa29/SafeNote_Mock/releases`.

---

## Security Note

Local authentication and the incident database use offline-first pure-Dart cryptography (`SHA-256` salted hashing + `SHA-256 CTR / HMAC-SHA256` Encrypt-then-MAC) backed by `SharedPreferences` for seamless Android and Web compatibility. For high-assurance production Android deployment, store the database master key inside Android Keystore via `flutter_secure_storage` and add a proper release signing keystore in `android/app/build.gradle.kts`.

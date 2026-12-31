# Smart Ledger

A local-first, privacy-focused Android personal finance tracker built with Flutter. **Smart Ledger** automatically captures transactions from mobile banking & e-wallet notifications, scans paper receipts on-device, tracks multi-wallet balances, and sends offline bill reminders — with all financial data stored 100% locally on your device.

## Key Features

- **Automatic Notification Capture (Android):** Reads incoming notifications from supported mobile banking & e-wallet apps (BCA mobile, myBCA, Livin' Mandiri, wondr by BNI, Bank Jago, BRImo, SeaBank, BSI Mobile, blu, GoPay, OVO, DANA) plus local Gmail bank email filtering, with built-in noise filtering (OTP/promo) and deduplication.
- **Receipt OCR & Share-to-App:** Capture receipts via camera, gallery, or Android Share (`ACTION_SEND`) from banking apps — processed entirely on-device with Google ML Kit Text Recognition.
- **Multi-Wallet & Balance Analytics:** Track balances across cash, bank accounts, and e-wallets with an interactive Donut/Pie chart breakdown and safe deletion validation (wallets with non-zero balances cannot be deleted).
- **Interactive Monthly Trends & Category Details:** Explore daily income & expense trend curves with interactive crosshair pointers, category breakdowns, and spending calendar with no-spend day streaks.
- **Custom Categories & Auto-Categorization:** Create, edit, and safely delete custom categories across **Expense**, **Income**, and **Bills**, complete with curated Lucide icons and keyword matching rules.
- **Bill Reminders with Installment Tenor & Local Notifications:** Track recurring bills and installment tenors (preset or custom months) with automatic total calculation and offline Android `AlarmManager` notifications (D-3, D-1, and due day at 09:00).
- **Opt-In OTA Updates:** Optionally check for new releases via GitHub Releases or a static JSON manifest and install APK updates directly from the app.

## Privacy & Architecture

- **100% Local Storage:** Powered by Drift (SQLite) on-device — no backend server, no account required, and zero cloud sync.
- **Offline-First:** Core recording, OCR, categorization, analytics, and bill notifications run completely offline.
- **Tech Stack:** Flutter (Dart), Riverpod, Drift (SQLite), Google ML Kit Text Recognition, Lucide Icons, and native Android Kotlin services (`NotificationListenerService`, `AlarmManager`, `FileProvider`).

## Getting Started

### Prerequisites

- Flutter SDK (`>=3.14`)
- Android SDK (API 24+)

### Run & Test

```bash
# Install dependencies
flutter pub get

# Generate Drift database code (if schema changes)
dart run build_runner build

# Run static analysis & unit/widget tests
flutter analyze
flutter test

# Build release APK
flutter build apk --release
```

## License

This project is intended for personal use.

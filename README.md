# Nx Ledger

Nx Ledger is a modern, offline-first mobile app for tracking jobs, payments, and outstanding balances per client.

## Features

- **Offline-First**: Uses SQLite for fast, local data storage.
- **Modern Dashboard**: High-level financial overview with summary cards.
- **Client Management**: Track clients, their projects, and their balances.
- **Job Tracking**: Monitor the status of every job (Paid, Partial, Unpaid).
- **Payment History**: Record Every payment with channel details and transaction codes.
- **Dark Mode Support**: Seamless transition between light and dark themes.

## Tech Stack

- **Flutter**: Cross-platform mobile development.
- **Riverpod**: Robust state management.
- **SQLite (sqflite)**: Persistent local storage.
- **Material 3**: Modern design system.
- **Google Fonts**: Custom typography (Outfit).

## Project Structure

```text
lib/
├── database/     # SQLite service
├── models/       # Data models (Client, Job, Payment)
├── providers/    # Riverpod state providers
├── screens/      # All app screens
├── theme/        # App styling and themes
├── widgets/      # Reusable UI components
└── main.dart     # Entry point
```

## Getting Started

1. Clone the repository.
2. Run `flutter pub get` to install dependencies.
3. Run `flutter run` to launch the app on your device or emulator.

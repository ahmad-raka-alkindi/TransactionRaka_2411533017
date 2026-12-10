# transactionraka_2411533017

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Firebase Authentication

The Android app uses Firebase Authentication with email and password. Keep the
Firebase Android configuration at `android/app/google-services.json` and ensure
its registered package matches `com.transaction.raka`. Enable the Email/Password
provider in Firebase Console under Authentication > Sign-in method.
Flutter options are generated in `lib/firebase_options.dart` by running
`flutterfire configure --project=transactionapps-329c9 --platforms=android`.

## Exchange rates

The currency calculator fetches the latest IDR rates from the public Frankfurter
API (`https://api.frankfurter.dev/v1/latest?base=IDR`). No API key is required.
The latest successful response is cached locally for offline viewing; cached
rates display their source and API date in the calculator.

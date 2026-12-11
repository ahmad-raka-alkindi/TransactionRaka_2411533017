# Transaction Raka

## Firebase setup

The Android app uses Firebase Authentication (email/password) and Cloud
Firestore. In the Firebase Console for `transactionapps-329c9`:

1. Enable **Authentication > Email/Password**.
2. Create a **Firestore Database**.
3. Publish the rules from [`firestore.rules`](firestore.rules).
4. Keep `android/app/google-services.json` registered for package
   `com.transaction.raka`.

The app stores records under `users/{uid}/transactions` and
`users/{uid}/wallets`. The rules restrict each user to their own documents.
The first successful online load migrates existing local transactions and
wallets to Firestore. Local copies are removed only after server verification;
conflicting records are left on the device and reported rather than overwritten.

Firestore's mobile offline persistence is enabled, so previously loaded data
can be viewed offline and offline writes are queued for synchronization when
connectivity returns. Firebase Authentication also keeps its normal local
session state. Exchange rates are fetched from the Frankfurter API and are not
stored locally.

## Exchange rates

The currency calculator fetches current IDR rates from the public Frankfurter
API (`https://api.frankfurter.dev/v1/latest?base=IDR`). No API key is required.

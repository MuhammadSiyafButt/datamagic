# DataMagic Firebase setup

## Firebase project
- Project ID: `datamagic-87717`
- Android package: `com.example.datamagic_lite`
- Android config: `android/app/google-services.json` is included.
- Web config: `lib/firebase_options.dart` is configured with the Web app values supplied for `datamagic_lite (web)`.

## Firestore security rules
The app reads and writes:
- `datasets/{datasetId}`
- `datasets/{datasetId}/rows/{rowId}`

The login screen is still demo-only and does not authenticate users. Firestore Production mode blocks client reads/writes until rules permit them. For a controlled classroom demo with non-sensitive test data only, you can temporarily use the contents of `firestore.rules.example` in Firebase Console → Firestore Database → Rules, then publish. Those rules allow public read/write access and are NOT safe for a real deployment. Before production, implement Firebase Authentication and owner-based access rules.

## Run on Web
From the project directory:

```bash
flutter pub get
flutter run -d chrome
```

## Run on Android
Connect an Android phone with USB debugging enabled, then run:

```bash
flutter pub get
flutter run
```

## Data model
- `datasets/{datasetId}`: name, type, headers, rowCount, uploadedAt
- `datasets/{datasetId}/rows/{rowId}`: values map and position

CSV, XLSX and XLS files are parsed in the client and rows are written to Firestore in batches.

## Current implementation notes
- Firebase initialization is configured for Web and Android.
- Dataset listing and row CRUD use Firestore.
- Login remains demo-only; Firebase Authentication has not been implemented.
- Dashboard charts have not yet been converted from their existing sample data to live dataset values.
- Build/runtime verification must be completed locally with the Flutter SDK before relying on the app for a demo.

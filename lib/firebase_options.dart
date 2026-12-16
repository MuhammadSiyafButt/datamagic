import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return const FirebaseOptions(
        apiKey: 'AIzaSyCMsX8legfbfhf5KN0-6K2MgSDTg7wnkPA',
        appId: '1:732161896283:web:9fdc54707dc175ca39f47e',
        messagingSenderId: '732161896283',
        projectId: 'datamagic-87717',
        authDomain: 'datamagic-87717.firebaseapp.com',
        storageBucket: 'datamagic-87717.firebasestorage.app',
      );
    }
    return const FirebaseOptions(
      apiKey: 'AIzaSyDjoJMwmb3SctA2duM4Z4TIGtFJV1kj4w4',
      appId: '1:732161896283:android:230413fa0ce7471539f47e',
      messagingSenderId: '732161896283',
      projectId: 'datamagic-87717',
      storageBucket: 'datamagic-87717.firebasestorage.app',
    );
  }
}

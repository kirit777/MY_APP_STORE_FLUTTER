import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDIBucCNP8VmdnNiL00J-6HmEsbxATouHk',
    appId: '1:922553140182:web:12fe31085f16a049819a77',
    messagingSenderId: '922553140182',
    projectId: 'appvault-store-32c73',
    authDomain: 'appvault-store-32c73.firebaseapp.com',
    storageBucket: 'appvault-store-32c73.firebasestorage.app',
    measurementId: 'G-JT9EESX74Y',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAM93rEvCBMsa7jfxV1CcmkTt6Cjcj-YSY',
    appId: '1:922553140182:android:74a95e8da774db6f819a77',
    messagingSenderId: '922553140182',
    projectId: 'appvault-store-32c73',
    storageBucket: 'appvault-store-32c73.firebasestorage.app',
  );
}

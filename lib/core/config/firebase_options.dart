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
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDWUMxGu_R8Zt_vZ_example_web_key',
    appId: '1:432926245490:web:1234567890abcdef',
    messagingSenderId: '432926245490',
    projectId: 'flutterpay-b3e07',
    authDomain: 'flutterpay-b3e07.firebaseapp.com',
    databaseURL: 'https://flutterpay-b3e07-default-rtdb.firebaseio.com',
    storageBucket: 'flutterpay-b3e07.appspot.com',
    measurementId: 'G-MEASUREMENT_ID',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDWUMxGu_R8Zt_vZ_example_android_key',
    appId: '1:432926245490:android:1234567890abcdef',
    messagingSenderId: '432926245490',
    projectId: 'flutterpay-b3e07',
    databaseURL: 'https://flutterpay-b3e07-default-rtdb.firebaseio.com',
    storageBucket: 'flutterpay-b3e07.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDWUMxGu_R8Zt_vZ_example_ios_key',
    appId: '1:432926245490:ios:1234567890abcdef',
    messagingSenderId: '432926245490',
    projectId: 'flutterpay-b3e07',
    databaseURL: 'https://flutterpay-b3e07-default-rtdb.firebaseio.com',
    storageBucket: 'flutterpay-b3e07.appspot.com',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDWUMxGu_R8Zt_vZ_example_macos_key',
    appId: '1:432926245490:macos:1234567890abcdef',
    messagingSenderId: '432926245490',
    projectId: 'flutterpay-b3e07',
    databaseURL: 'https://flutterpay-b3e07-default-rtdb.firebaseio.com',
    storageBucket: 'flutterpay-b3e07.appspot.com',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDWUMxGu_R8Zt_vZ_example_windows_key',
    appId: '1:432926245490:windows:1234567890abcdef',
    messagingSenderId: '432926245490',
    projectId: 'flutterpay-b3e07',
    databaseURL: 'https://flutterpay-b3e07-default-rtdb.firebaseio.com',
    storageBucket: 'flutterpay-b3e07.appspot.com',
  );
}

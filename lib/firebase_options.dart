import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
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
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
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
    apiKey: 'AIzaSyB3xMDYTq-A6pUe4oAXOsIMj5MoatzEWaE',
    appId: '1:251842146532:web:735cafba89cf0afbef3cf1',
    messagingSenderId: '251842146532',
    projectId: 'mantrana-71007',
    authDomain: 'mantrana-71007.firebaseapp.com',
    storageBucket: 'mantrana-71007.firebasestorage.app',
    measurementId: 'G-MQP8WTXPTY',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCfdiwWRfzQ2gnX-CPEbELP0NibR7J5pV8',
    appId: '1:251842146532:ios:0f9e9ee6fd148e3def3cf1',
    messagingSenderId: '251842146532',
    projectId: 'mantrana-71007',
    storageBucket: 'mantrana-71007.firebasestorage.app',
    iosBundleId: 'com.golder.mantrana',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDgmlYl_Owd46BBwq8FH74e1KUjRUuihh8',
    appId: '1:251842146532:android:1a7e29d2c4bd7ebfef3cf1',
    messagingSenderId: '251842146532',
    projectId: 'mantrana-71007',
    storageBucket: 'mantrana-71007.firebasestorage.app',
  );
}

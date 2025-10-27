// File generated manually from google-services.json
// This contains Firebase configuration for different platforms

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
        return macos;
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
    apiKey: 'AIzaSyBM8aCga7IpirK_HG06PW-NkBdXCPI2QTs',
    appId: '1:339884158193:web:PLACEHOLDER',
    messagingSenderId: '339884158193',
    projectId: 'furfectmeal-project',
    authDomain: 'furfectmeal-project.firebaseapp.com',
    storageBucket: 'furfectmeal-project.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBM8aCga7IpirK_HG06PW-NkBdXCPI2QTs',
    appId: '1:339884158193:android:c1f7b16a382492d6c6cd50',
    messagingSenderId: '339884158193',
    projectId: 'furfectmeal-project',
    storageBucket: 'furfectmeal-project.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBM8aCga7IpirK_HG06PW-NkBdXCPI2QTs',
    appId: '1:339884158193:ios:PLACEHOLDER',
    messagingSenderId: '339884158193',
    projectId: 'furfectmeal-project',
    storageBucket: 'furfectmeal-project.firebasestorage.app',
    iosBundleId: 'com.example.protoApp',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBM8aCga7IpirK_HG06PW-NkBdXCPI2QTs',
    appId: '1:339884158193:ios:PLACEHOLDER',
    messagingSenderId: '339884158193',
    projectId: 'furfectmeal-project',
    storageBucket: 'furfectmeal-project.firebasestorage.app',
    iosBundleId: 'com.example.protoApp',
  );
}

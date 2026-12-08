import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web - '
        'you can reconfigure this by running the FlutterFire CLI again.',
      );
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

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBiRBZIZGiJfmkRWHVNJY67Cd-TApWSIws',
    appId: '1:610402735913:android:d643ea14d44779fa1d0938',
    messagingSenderId: '610402735913',
    projectId: 'quranity-d6acb',
    storageBucket: 'quranity-d6acb.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyA7_54iI-fBBTlb6w9ZCHIkbRnSCD5WXlk',
    appId: '1:610402735913:ios:b4bdc40f99ef40b01d0938',
    messagingSenderId: '610402735913',
    projectId: 'quranity-d6acb',
    storageBucket: 'quranity-d6acb.firebasestorage.app',
    iosBundleId: 'com.quranityllc.quranity',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyA7_54iI-fBBTlb6w9ZCHIkbRnSCD5WXlk',
    appId: '1:610402735913:ios:b4bdc40f99ef40b01d0938',
    messagingSenderId: '610402735913',
    projectId: 'quranity-d6acb',
    storageBucket: 'quranity-d6acb.firebasestorage.app',
    iosBundleId: 'com.quranityllc.quranity',
  );
}


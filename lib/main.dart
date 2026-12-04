import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'app/app.dart';

/// reCAPTCHA v3 site key for Firebase App Check on the web. Given at build
/// time, e.g. `flutter build web --dart-define=RECAPTCHA_SITE_KEY=6Lc...`
/// (Firebase console → App Check → Apps → web app). With App Check on, only
/// the real Mantrana web app can reach the database, so scripts and bots
/// cannot, for example, try guardian access codes.
const _recaptchaSiteKey = String.fromEnvironment('RECAPTCHA_SITE_KEY');

/// Development only: use the local Firebase emulators (made-up data) instead
/// of the real project: `flutter run --dart-define=USE_EMULATOR=true`.
const _useEmulator = bool.fromEnvironment('USE_EMULATOR');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (kDebugMode && _useEmulator) {
      FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8390);
      await FirebaseAuth.instance.useAuthEmulator('localhost', 9199);
    }
    // Each browser tab has its own sign-in; it ends when the tab is closed.
    // (web/index.html also clears it unless the page was refreshed.)
    if (kIsWeb) await FirebaseAuth.instance.setPersistence(Persistence.SESSION);
    await _startAppCheck();
  } catch (e) {
    debugPrint('Firebase initialization warning: $e');
    // For development, it continues even if Firebase isn't configured yet
  }

  runApp(const MantranaApp());
}

/// Turns on App Check for the web app when a site key was given. Without a
/// key (local development) the app runs as before.
Future<void> _startAppCheck() async {
  if (!kIsWeb || _recaptchaSiteKey.isEmpty) return;
  try {
    await FirebaseAppCheck.instance.activate(providerWeb: ReCaptchaV3Provider(_recaptchaSiteKey));
  } catch (e) {
    debugPrint('App Check could not start: $e');
  }
}

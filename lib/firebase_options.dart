import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Opcoes oficiais de conexao com o Firebase para Web e Android.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions nao suportado para esta plataforma.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDFjwBicUng-LJLc8c5kP5-IfKwOZUBhxU',
    appId: '1:604609151843:web:f6d98357ff3718364bc956',
    messagingSenderId: '604609151843',
    projectId: 'desbravo-3dc68',
    authDomain: 'desbravo-3dc68.firebaseapp.com',
    storageBucket: 'desbravo-3dc68.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDVd2ETpkcer1_SSgs58gcngrdE9lCl-CU',
    appId: '1:604609151843:android:199f6dc08983bf544bc956',
    messagingSenderId: '604609151843',
    projectId: 'desbravo-3dc68',
    storageBucket: 'desbravo-3dc68.firebasestorage.app',
  );
}

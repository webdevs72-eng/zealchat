import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../utils/logger.dart';
import 'firebase_options.dart';

class FirebaseConfig {
  static Future<void> initializeFirebase() async {
    try {
      appLogger.i('Initializing Firebase...');

      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        appLogger.d('Firebase Core initialized');
      } on FirebaseException catch (e) {
        if (e.code == 'duplicate-app') {
          appLogger.d('Firebase already initialized, using existing instance');
        } else {
          rethrow;
        }
      }

      // Configure Firestore settings for optimal performance
      FirebaseFirestore.instance.settings = Settings(
        persistenceEnabled: kIsWeb ? false : true,  // Disable on web - causes stale data
        cacheSizeBytes: kIsWeb ? 1048576 : Settings.CACHE_SIZE_UNLIMITED, // 1MB on web, unlimited on mobile
      );
      appLogger.d('Firestore configured with persistence');

      // Configure Auth persistence for all platforms
      try {
        if (kIsWeb) {
          await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
          appLogger.d('Firebase Auth persistence set to LOCAL for web');
        } else {
          // On mobile, Firebase Auth persistence is automatic, but we can verify it
          appLogger.d('Firebase Auth using default mobile persistence');
          
          // Enable auth state persistence (this is default but being explicit helps with Pixel devices)
          await FirebaseAuth.instance.setSettings(
            appVerificationDisabledForTesting: false,
            forceRecaptchaFlow: false,
          );
        }
      } catch (e) {
        appLogger.w('Firebase Auth persistence configuration: $e');
      }

      // DON'T initialize FCM or Storage here - they're initialized in main.dart background
      // Initializing them here blocks the UI for 10-20 seconds

      appLogger.i('Firebase Core initialization completed (non-blocking)');
    } catch (e, stackTrace) {
      appLogger.e('Firebase initialization failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Convenience getters
  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseFirestore get firestore => FirebaseFirestore.instance;
  static FirebaseDatabase get realtimeDb => FirebaseDatabase.instance;
  static FirebaseStorage get storage => FirebaseStorage.instance;
  static FirebaseMessaging get messaging => FirebaseMessaging.instance;
}

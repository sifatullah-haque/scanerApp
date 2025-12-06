import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../config/firebase_config.dart';
import '../firebase_options.dart';

/// Service for Firebase operations.
class FirebaseService {
  static FirebaseFirestore? _firestore;
  static bool _isInitialized = false;

  /// Initialize Firebase
  static Future<void> initialize() async {
    if (_isInitialized && _firestore != null) {
      print('[Firebase] Already initialized');
      return;
    }

    try {
      // Check if Firebase is already initialized
      try {
        Firebase.app();
        _firestore = FirebaseFirestore.instance;
        _isInitialized = true;
        print('[Firebase] Already initialized (existing app)');
        return;
      } catch (_) {
        // Firebase not initialized, continue
      }

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _firestore = FirebaseFirestore.instance;
      _isInitialized = true;
      print('[Firebase] Initialized successfully');
    } catch (e) {
      print('[Firebase] Initialization error: $e');
      print('[Firebase] Make sure google-services.json (Android) or GoogleService-Info.plist (iOS) is configured');
      _isInitialized = false;
      _firestore = null;
      // Don't rethrow - allow app to continue without Firebase
    }
  }

  /// Check if Firebase is initialized
  static bool get isInitialized => _isInitialized && _firestore != null;

  /// Get Firestore instance
  static FirebaseFirestore? get firestore {
    if (!isInitialized) {
      print('[Firebase] WARNING: Firebase not initialized. Returning null.');
      return null;
    }
    return _firestore;
  }

  /// Store or update FCM token for a user
  static Future<void> storeFcmToken({
    required String userId,
    required String nfcId,
    required String fcmToken,
    String? deviceId,
  }) async {
    if (!isInitialized) {
      print('[Firebase] Cannot store FCM token - Firebase not initialized');
      return;
    }

    try {
      final db = firestore;
      if (db == null) return;

      final docRef = db
          .collection(FirebaseConfig.fcmTokensCollection)
          .doc(userId);

      await docRef.set({
        FirebaseConfig.userIdField: userId,
        FirebaseConfig.nfcIdField: nfcId,
        FirebaseConfig.fcmTokenField: fcmToken,
        FirebaseConfig.deviceIdField: deviceId ?? '',
        FirebaseConfig.timestampField: FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('[Firebase] FCM token stored for user: $userId');
    } catch (e) {
      print('[Firebase] Error storing FCM token: $e');
      // Don't rethrow - allow app to continue
    }
  }

  /// Get FCM token for a user
  static Future<String?> getFcmToken(String userId) async {
    if (!isInitialized) {
      print('[Firebase] Cannot get FCM token - Firebase not initialized');
      return null;
    }

    try {
      final db = firestore;
      if (db == null) return null;

      final doc = await db
          .collection(FirebaseConfig.fcmTokensCollection)
          .doc(userId)
          .get();

      if (doc.exists) {
        final data = doc.data();
        return data?[FirebaseConfig.fcmTokenField] as String?;
      }
      return null;
    } catch (e) {
      print('[Firebase] Error getting FCM token: $e');
      return null;
    }
  }

  /// Get FCM token by NFC ID
  static Future<String?> getFcmTokenByNfcId(String nfcId) async {
    if (!isInitialized) {
      print('[Firebase] Cannot get FCM token - Firebase not initialized');
      return null;
    }

    try {
      final db = firestore;
      if (db == null) return null;

      final querySnapshot = await db
          .collection(FirebaseConfig.fcmTokensCollection)
          .where(FirebaseConfig.nfcIdField, isEqualTo: nfcId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final data = querySnapshot.docs.first.data();
        return data[FirebaseConfig.fcmTokenField] as String?;
      }
      return null;
    } catch (e) {
      print('[Firebase] Error getting FCM token by NFC ID: $e');
      return null;
    }
  }

  /// Record check-in event
  static Future<void> recordCheckIn({
    required String userId,
    required String nfcId,
    required String location,
  }) async {
    if (!isInitialized) {
      print('[Firebase] Cannot record check-in - Firebase not initialized');
      return;
    }

    try {
      final db = firestore;
      if (db == null) return;

      await db.collection(FirebaseConfig.checkInsCollection).add({
        FirebaseConfig.userIdField: userId,
        FirebaseConfig.nfcIdField: nfcId,
        'location': location,
        FirebaseConfig.timestampField: FieldValue.serverTimestamp(),
      });
      print('[Firebase] Check-in recorded for user: $userId');
    } catch (e) {
      print('[Firebase] Error recording check-in: $e');
      // Don't rethrow - check-in should still work even if Firebase fails
    }
  }
}


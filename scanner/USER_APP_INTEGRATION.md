# User App Integration Guide

This guide explains how to integrate the notification system into your user mobile app.

## Overview

The user app will:
1. Allow users to login via NFC card
2. Store FCM tokens in Firebase
3. Receive push notifications when they check in at the admin/scanner app

## Project Structure for User App

```
user_app/
├── lib/
│   ├── main.dart
│   ├── config/
│   │   └── firebase_config.dart
│   ├── models/
│   │   ├── user_model.dart
│   │   └── check_in_model.dart
│   ├── services/
│   │   ├── firebase_service.dart
│   │   ├── fcm_service.dart
│   │   ├── nfc_service.dart
│   │   └── auth_service.dart
│   ├── pages/
│   │   ├── login_page.dart
│   │   ├── home_page.dart
│   │   ├── check_in_history_page.dart
│   │   └── profile_page.dart
│   └── widgets/
│       └── (reusable widgets)
├── pubspec.yaml
└── README.md
```

## Step 1: Create Flutter Project

```bash
flutter create user_app
cd user_app
```

## Step 2: Add Dependencies

Add to `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^3.6.0
  firebase_messaging: ^15.1.3
  cloud_firestore: ^5.4.4
  flutter_nfc_kit: ^3.3.3
  shared_preferences: ^2.2.2
  http: ^1.2.2
```

Run:
```bash
flutter pub get
```

## Step 3: Firebase Setup

Follow the same Firebase setup as the admin app:
1. Add Firebase to your project
2. Download `google-services.json` (Android) and `GoogleService-Info.plist` (iOS)
3. Configure Firebase in your app

## Step 4: Create Firebase Service

Create `lib/services/firebase_service.dart`:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class FirebaseService {
  static FirebaseFirestore? _firestore;
  static FirebaseMessaging? _messaging;

  static Future<void> initialize() async {
    await Firebase.initializeApp();
    _firestore = FirebaseFirestore.instance;
    _messaging = FirebaseMessaging.instance;
    
    // Request notification permissions
    await _messaging!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  static FirebaseFirestore get firestore => _firestore!;
  static FirebaseMessaging get messaging => _messaging!;
}
```

## Step 5: Create FCM Token Service

Create `lib/services/fcm_service.dart`:

```dart
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_service.dart';

class FcmService {
  static String? _fcmToken;

  /// Initialize FCM and get token
  static Future<String?> initialize() async {
    try {
      // Get FCM token
      _fcmToken = await FirebaseService.messaging.getToken();
      
      print('[FCM] Token: $_fcmToken');
      
      // Listen for token refresh
      FirebaseService.messaging.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
        print('[FCM] Token refreshed: $newToken');
        // Update token in Firebase if user is logged in
      });
      
      return _fcmToken;
    } catch (e) {
      print('[FCM] Error getting token: $e');
      return null;
    }
  }

  /// Store FCM token in Firebase
  static Future<void> storeToken({
    required String userId,
    required String nfcId,
  }) async {
    if (_fcmToken == null) {
      await initialize();
    }
    
    if (_fcmToken == null) return;

    try {
      await FirebaseService.firestore
          .collection('fcm_tokens')
          .doc(userId)
          .set({
        'user_id': userId,
        'nfc_id': nfcId,
        'fcm_token': _fcmToken,
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      print('[FCM] Token stored for user: $userId');
    } catch (e) {
      print('[FCM] Error storing token: $e');
    }
  }

  /// Setup notification handlers
  static void setupNotificationHandlers() {
    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('[FCM] Foreground message: ${message.notification?.title}');
      // Show local notification or update UI
    });

    // Handle background messages (must be top-level function)
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Handle notification taps
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('[FCM] Notification opened: ${message.notification?.title}');
      // Navigate to relevant page
    });
  }

  static String? get token => _fcmToken;
}

// Top-level function for background messages
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('[FCM] Background message: ${message.notification?.title}');
}
```

## Step 6: Create NFC Login Service

Create `lib/services/nfc_auth_service.dart`:

```dart
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_service.dart';

class NfcAuthService {
  /// Login user via NFC card
  static Future<Map<String, dynamic>?> loginWithNfc() async {
    try {
      // Read NFC tag
      final tag = await FlutterNfcKit.poll(
        timeout: const Duration(seconds: 20),
      );
      
      final nfcId = tag.id.replaceAll(' ', '').toUpperCase().trim();
      
      // Find user in Firestore by NFC ID
      final querySnapshot = await FirebaseService.firestore
          .collection('users') // You'll need to create this collection
          .where('nfc_id', isEqualTo: nfcId)
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isEmpty) {
        return null; // User not found
      }
      
      final userData = querySnapshot.docs.first.data();
      
      await FlutterNfcKit.finish();
      
      return {
        'user_id': userData['user_id'],
        'name': userData['name'],
        'nfc_id': nfcId,
      };
    } catch (e) {
      print('[NFC Auth] Error: $e');
      return null;
    }
  }
}
```

## Step 7: Create Login Page

Create `lib/pages/login_page.dart`:

```dart
import 'package:flutter/material.dart';
import '../services/nfc_auth_service.dart';
import '../services/fcm_service.dart';
import 'home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _loading = false;
  String? _error;

  Future<void> _loginWithNfc() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final userData = await NfcAuthService.loginWithNfc();
      
      if (userData != null) {
        // Store FCM token
        await FcmService.storeToken(
          userId: userData['user_id'],
          nfcId: userData['nfc_id'],
        );
        
        // Navigate to home
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => HomePage(userData: userData),
            ),
          );
        }
      } else {
        setState(() {
          _error = 'User not found. Please contact admin.';
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Login failed: $e';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.nfc, size: 80),
            const SizedBox(height: 20),
            const Text('Tap your NFC card to login'),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: _loading ? null : _loginWithNfc,
              icon: const Icon(Icons.nfc),
              label: Text(_loading ? 'Scanning...' : 'Login with NFC'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
```

## Step 8: Initialize in main.dart

Update `lib/main.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/firebase_service.dart';
import 'services/fcm_service.dart';
import 'pages/login_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await FirebaseService.initialize();
  
  // Initialize FCM
  await FcmService.initialize();
  FcmService.setupNotificationHandlers();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'User App',
      home: const LoginPage(),
    );
  }
}
```

## Step 9: Handle Notifications

In your home page or notification handler:

```dart
// Listen for notifications
FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  // Show notification
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(message.notification?.title ?? 'Notification'),
      content: Text(message.notification?.body ?? ''),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
  
  // Handle data payload
  if (message.data['type'] == 'check_in') {
    // Update UI, show check-in confirmation, etc.
  }
});
```

## Step 10: Create Users Collection in Firestore

You need to create a `users` collection in Firestore with this structure:

```javascript
users/
  {userId}/
    user_id: "u001"
    name: "John Doe"
    nfc_id: "TAG126"
    email: "john@example.com" // optional
    created_at: timestamp
```

## Testing Flow

1. **User App**:
   - User opens app
   - Taps NFC card to login
   - FCM token is stored in Firebase

2. **Admin App**:
   - Admin scans user's NFC card
   - System verifies user
   - Notification is sent to user's device

3. **User App**:
   - User receives notification
   - Can view check-in history
   - Can see attendance records

## Security Considerations

1. **Firestore Rules**: Update security rules to require authentication
2. **FCM Token Storage**: Encrypt tokens if storing locally
3. **NFC Data**: Validate NFC data before processing
4. **API Keys**: Never commit API keys to version control

## Additional Features to Implement

1. **Check-in History**: Display user's check-in records
2. **Profile Management**: Allow users to update their profile
3. **Notifications Settings**: Let users manage notification preferences
4. **Offline Support**: Cache data for offline access
5. **Biometric Auth**: Add fingerprint/face unlock as additional security

## Troubleshooting

### FCM Token not stored
- Check Firebase initialization
- Verify Firestore permissions
- Check network connectivity

### Notifications not received
- Verify FCM token is stored correctly
- Check notification permissions
- Verify FCM Server Key in admin app
- Check device internet connection

### NFC login fails
- Verify NFC is enabled on device
- Check NFC card is properly formatted
- Verify user exists in Firestore

## Support

For issues or questions, refer to:
- Firebase Documentation: https://firebase.google.com/docs
- Flutter Firebase: https://firebase.flutter.dev/
- FCM Guide: https://firebase.google.com/docs/cloud-messaging


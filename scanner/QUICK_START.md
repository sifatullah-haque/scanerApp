# Quick Start Guide - Firebase & Notifications

## 🚀 Quick Setup (5 Steps)

### 1. Install Dependencies
```bash
cd scanner
flutter pub get
```

### 2. Setup Firebase CLI
```bash
npm install -g firebase-tools
firebase login
firebase init
# Select: Firestore, Project: raspberryPiProjct
```

### 3. Add Firebase Config Files
- **Android**: Download `google-services.json` → Place in `android/app/`
- **iOS**: Download `GoogleService-Info.plist` → Place in `ios/Runner/`

### 4. Get FCM Server Key
- Firebase Console > Project Settings > Cloud Messaging
- Copy "Server Key"
- Update `lib/services/notification_service.dart` line 11:
  ```dart
  static const String _fcmServerKey = 'YOUR_ACTUAL_KEY_HERE';
  ```

### 5. Enable Firestore
- Firebase Console > Firestore Database > Create database
- Start in test mode

## ✅ Test It

1. Run the app - Check logs for: `[Firebase] Initialized successfully`
2. Scan an NFC card - Notification should be sent automatically
3. Check Firestore - Verify `fcm_tokens` collection has data

## 📱 User App Setup

See `USER_APP_INTEGRATION.md` for complete user app setup guide.

## 🔧 Troubleshooting

- **Firebase not initializing?** → Check config files are in correct location
- **Notifications not sending?** → Verify FCM Server Key is set
- **Token not found?** → User must login via user app first

## 📚 Full Documentation

- `FIREBASE_SETUP.md` - Detailed Firebase setup
- `USER_APP_INTEGRATION.md` - User app integration guide
- `lib/services/README_NOTIFICATIONS.md` - Notification system docs


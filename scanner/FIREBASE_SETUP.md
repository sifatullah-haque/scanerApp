# Firebase Setup Guide

## Prerequisites
- Firebase project created: `raspberryPiProjct`
- Firebase CLI installed
- Flutter project set up

## Step 1: Install Firebase CLI

```bash
npm install -g firebase-tools
```

## Step 2: Login to Firebase

```bash
firebase login
```

## Step 3: Initialize Firebase in Your Project

```bash
cd scanner
firebase init
```

Select the following options:
- **Firestore**: Yes (for storing FCM tokens)
- **Functions**: No (optional, for future use)
- **Hosting**: No
- **Storage**: No
- **Emulators**: No

Select your project: `raspberryPiProjct`

## Step 4: Add Firebase Configuration Files

### Android Setup

1. Download `google-services.json` from Firebase Console:
   - Go to Firebase Console > Project Settings
   - Under "Your apps", select Android app
   - Download `google-services.json`
   - Place it in: `android/app/google-services.json`

2. Update `android/build.gradle`:
```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.4.0'
    }
}
```

3. Update `android/app/build.gradle`:
```gradle
apply plugin: 'com.google.gms.google-services'
```

### iOS Setup

1. Download `GoogleService-Info.plist` from Firebase Console:
   - Go to Firebase Console > Project Settings
   - Under "Your apps", select iOS app
   - Download `GoogleService-Info.plist`
   - Place it in: `ios/Runner/GoogleService-Info.plist`

2. Update `ios/Podfile`:
```ruby
platform :ios, '12.0'
```

3. Run:
```bash
cd ios
pod install
```

## Step 5: Get FCM Server Key

1. Go to Firebase Console > Project Settings > Cloud Messaging
2. Copy the **Server Key** (Legacy)
3. Update `lib/services/notification_service.dart`:
   - Replace `YOUR_FCM_SERVER_KEY_HERE` with your actual server key

**⚠️ IMPORTANT**: For production, store this key securely (environment variables, secure storage, etc.)

## Step 6: Enable Firestore

1. Go to Firebase Console > Firestore Database
2. Click "Create database"
3. Start in **test mode** (for development)
4. Choose a location

## Step 7: Firestore Security Rules (Development)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Allow read/write access to FCM tokens
    match /fcm_tokens/{userId} {
      allow read, write: if true; // Change this for production!
    }
    
    // Allow read/write access to check-ins
    match /check_ins/{checkInId} {
      allow read, write: if true; // Change this for production!
    }
  }
}
```

**⚠️ WARNING**: These rules allow public access. Update them for production with proper authentication!

## Step 8: Install Dependencies

```bash
flutter pub get
```

## Step 9: Test Firebase Connection

Run the app and check logs for:
```
[Firebase] Initialized successfully
```

## Troubleshooting

### Firebase not initializing
- Check if `google-services.json` (Android) or `GoogleService-Info.plist` (iOS) is in the correct location
- Verify package name matches Firebase project configuration
- Check Firebase dependencies in `pubspec.yaml`

### FCM Notifications not working
- Verify FCM Server Key is set correctly
- Check device has internet connection
- Verify FCM token is stored in Firestore
- Check Firebase Console > Cloud Messaging for delivery status

## Next Steps

1. Set up the user app (see `USER_APP_INTEGRATION.md`)
2. Configure production Firestore security rules
3. Set up environment variables for FCM Server Key
4. Test notification flow end-to-end


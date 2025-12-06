# Android Firebase Setup - Quick Fix

## The Problem
You're getting this error:
```
Failed to load FirebaseOptions from resource. Check that you have defined values.xml correctly.
```

This means `google-services.json` is missing or not configured properly.

## Solution (3 Steps)

### Step 1: Download google-services.json

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **raspberryPiProjct**
3. Click the **⚙️ Settings** icon (gear) → **Project settings**
4. Scroll down to **Your apps** section
5. If you don't have an Android app, click **Add app** → Select **Android**
6. Enter:
   - **Package name**: `com.example.scanner` (must match your app)
   - **App nickname**: Scanner App (optional)
   - **Debug signing certificate**: Leave blank for now
7. Click **Register app**
8. Download `google-services.json`
9. **Place it here**: `scanner/android/app/google-services.json`

### Step 2: Verify Build Files

I've already updated your build files, but verify:

**`android/build.gradle.kts`** should have:
```kotlin
buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath("com.google.gms:google-services:4.4.2")
    }
}
```

**`android/app/build.gradle.kts`** should have:
```kotlin
plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")  // ← This line
}
```

### Step 3: Clean and Rebuild

```bash
cd scanner
flutter clean
flutter pub get
flutter run
```

## Verify It Works

After running, you should see in logs:
```
[Firebase] Initialized successfully
[Main] ✅ Firebase ready - notifications enabled
```

Instead of:
```
[Firebase] Initialization error: ...
[Main] ⚠️ Firebase not initialized
```

## File Structure

After setup, your structure should be:
```
scanner/
├── android/
│   ├── app/
│   │   ├── google-services.json  ← MUST BE HERE
│   │   └── build.gradle.kts
│   └── build.gradle.kts
└── lib/
```

## Troubleshooting

### Still getting error?

1. **Check file location**: `google-services.json` must be in `android/app/` (not `android/`)
2. **Check package name**: Must match `com.example.scanner` in Firebase Console
3. **Clean build**: Run `flutter clean` then rebuild
4. **Check file content**: Open `google-services.json` - it should have JSON with your project info

### Package name mismatch?

If your package name is different:
1. Check `android/app/build.gradle.kts` → `applicationId`
2. Make sure it matches the package name in Firebase Console
3. Or create a new Android app in Firebase with the correct package name

## Quick Test

After setup, scan an NFC card. You should see:
```
[Firebase] Initialized successfully
[Notification] No FCM token found for NFC ID: ...
```

The second message is normal - it means Firebase works, but the user hasn't logged in via the user app yet to store their FCM token.


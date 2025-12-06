# Notification System Documentation

## Overview

This notification system sends push notifications to users when they check in at the admin/scanner app.

## Architecture

```
Admin App (Scanner)
    ↓
User checks in via NFC
    ↓
API verifies user
    ↓
NotificationService sends FCM notification
    ↓
Firebase Cloud Messaging
    ↓
User App receives notification
```

## Components

### 1. FirebaseService
- Manages Firebase initialization
- Stores/retrieves FCM tokens
- Records check-in events

### 2. NotificationService
- Sends FCM notifications
- Handles notification payloads
- Provides check-in notification helper

### 3. ApiClient
- Integrates notification sending into verification flow
- Automatically sends notifications on successful check-in

## Flow Diagram

```
┌─────────────┐
│  User App   │
│             │
│ 1. Login    │───┐
│    via NFC  │   │
└─────────────┘   │
                  │ Store FCM Token
                  ↓
         ┌─────────────────┐
         │   Firebase       │
         │   Firestore      │
         │                  │
         │ fcm_tokens/      │
         │   {userId}/      │
         │     fcm_token    │
         └─────────────────┘
                  │
                  │ Retrieve Token
                  ↓
┌─────────────┐
│ Admin App   │
│             │
│ 2. Scan NFC │
│ 3. Verify   │
│ 4. Send     │───→ FCM Server ───→ User Device
│    Notif    │
└─────────────┘
```

## Configuration

### FCM Server Key

1. Get Server Key from Firebase Console:
   - Firebase Console > Project Settings > Cloud Messaging
   - Copy "Server Key" (Legacy)

2. Update `notification_service.dart`:
   ```dart
   static const String _fcmServerKey = 'YOUR_ACTUAL_SERVER_KEY';
   ```

### Firebase Collections

The system uses these Firestore collections:

1. **fcm_tokens** - Stores FCM tokens for users
   ```
   fcm_tokens/
     {userId}/
       user_id: string
       nfc_id: string
       fcm_token: string
       device_id: string
       timestamp: timestamp
   ```

2. **check_ins** - Records check-in events
   ```
   check_ins/
     {checkInId}/
       user_id: string
       nfc_id: string
       location: string
       timestamp: timestamp
   ```

## Usage

### Sending Check-in Notification

The notification is automatically sent when a user is verified:

```dart
// In api_client.dart - verifyTag()
if (result.exists && result.userId != null) {
  NotificationService.sendCheckInNotification(
    nfcId: normalizedId,
    userName: result.name!,
    location: 'Main Office',
  );
}
```

### Manual Notification

You can also send notifications manually:

```dart
// By NFC ID
await NotificationService.sendNotificationByNfcId(
  nfcId: 'TAG126',
  title: 'Custom Title',
  body: 'Custom message',
  data: {'type': 'custom', 'value': '123'},
);

// By User ID
await NotificationService.sendNotificationByUserId(
  userId: 'u001',
  title: 'Custom Title',
  body: 'Custom message',
);
```

## Notification Payload

### Check-in Notification

```json
{
  "notification": {
    "title": "Check-in Successful",
    "body": "Welcome John! You have successfully checked in."
  },
  "data": {
    "type": "check_in",
    "nfc_id": "TAG126",
    "user_name": "John Doe",
    "location": "Main Office",
    "timestamp": "2024-01-15T10:30:00Z"
  }
}
```

## Error Handling

The notification system is designed to fail gracefully:

- If FCM token is not found, verification still succeeds
- If notification fails to send, it's logged but doesn't affect check-in
- All errors are logged for debugging

## Testing

### Test Notification Flow

1. **Setup User App**:
   - User logs in via NFC
   - FCM token is stored in Firebase

2. **Test Check-in**:
   - Admin scans user's NFC card
   - Check logs for: `[Notification] Notification sent successfully`
   - User should receive notification

3. **Verify in Firebase Console**:
   - Check Firestore > fcm_tokens collection
   - Verify token is stored
   - Check check_ins collection for records

## Troubleshooting

### Notifications not sending

1. **Check FCM Server Key**:
   - Verify key is set correctly
   - Ensure key is from correct Firebase project

2. **Check FCM Token**:
   - Verify token exists in Firestore
   - Check token format is correct

3. **Check Network**:
   - Ensure device has internet connection
   - Check Firebase service status

4. **Check Logs**:
   - Look for `[Notification]` logs
   - Check for error messages

### Token not found

- User may not have logged in via user app
- Token may have expired (FCM tokens can refresh)
- Check Firestore for token existence

## Security Best Practices

1. **FCM Server Key**:
   - Store in environment variables
   - Never commit to version control
   - Use secure storage for production

2. **Firestore Rules**:
   - Implement proper authentication
   - Restrict access to authorized users only
   - Validate data on write

3. **Token Management**:
   - Handle token refresh
   - Remove tokens when user logs out
   - Validate token format

## Future Enhancements

1. **Notification Preferences**:
   - Allow users to customize notifications
   - Support different notification types

2. **Rich Notifications**:
   - Add images
   - Add action buttons
   - Custom notification sounds

3. **Notification History**:
   - Store notification history
   - Allow users to view past notifications

4. **Batch Notifications**:
   - Send to multiple users
   - Scheduled notifications
   - Notification templates


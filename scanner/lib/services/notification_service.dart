import 'package:http/http.dart' as http;
import 'dart:convert';

import '../services/firebase_service.dart';

/// Service for sending push notifications via FCM.
class NotificationService {
  // FCM Server Key - This should be stored securely (environment variable or secure storage)
  // Get this from Firebase Console > Project Settings > Cloud Messaging > Server Key
  static const String _fcmServerKey = 'YOUR_FCM_SERVER_KEY_HERE';
  static const String _fcmUrl = 'https://fcm.googleapis.com/fcm/send';

  /// Send notification to a user by NFC ID
  static Future<bool> sendNotificationByNfcId({
    required String nfcId,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    // Check if Firebase is initialized
    if (!FirebaseService.isInitialized) {
      print('[Notification] Firebase not initialized - skipping notification');
      return false;
    }

    try {
      // Get FCM token from Firebase
      final fcmToken = await FirebaseService.getFcmTokenByNfcId(nfcId);
      
      if (fcmToken == null || fcmToken.isEmpty) {
        print('[Notification] No FCM token found for NFC ID: $nfcId');
        print('[Notification] User may not have logged in via user app yet');
        return false;
      }

      return await sendNotification(
        fcmToken: fcmToken,
        title: title,
        body: body,
        data: data,
      );
    } catch (e) {
      print('[Notification] Error sending notification by NFC ID: $e');
      return false;
    }
  }

  /// Send notification to a user by User ID
  static Future<bool> sendNotificationByUserId({
    required String userId,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Get FCM token from Firebase
      final fcmToken = await FirebaseService.getFcmToken(userId);
      
      if (fcmToken == null || fcmToken.isEmpty) {
        print('[Notification] No FCM token found for user: $userId');
        return false;
      }

      return await sendNotification(
        fcmToken: fcmToken,
        title: title,
        body: body,
        data: data,
      );
    } catch (e) {
      print('[Notification] Error sending notification by user ID: $e');
      return false;
    }
  }

  /// Send notification directly using FCM token
  static Future<bool> sendNotification({
    required String fcmToken,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      if (_fcmServerKey == 'YOUR_FCM_SERVER_KEY_HERE') {
        print('[Notification] ERROR: FCM Server Key not configured!');
        print('[Notification] Please set _fcmServerKey in notification_service.dart');
        return false;
      }

      final payload = {
        'to': fcmToken,
        'notification': {
          'title': title,
          'body': body,
          'sound': 'default',
        },
        'data': data ?? {},
        'priority': 'high',
      };

      final response = await http.post(
        Uri.parse(_fcmUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'key=$_fcmServerKey',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == 1) {
          print('[Notification] Notification sent successfully');
          return true;
        } else {
          print('[Notification] Failed to send: ${responseData['results']}');
          return false;
        }
      } else {
        print('[Notification] HTTP error: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      print('[Notification] Error sending notification: $e');
      return false;
    }
  }

  /// Send check-in notification
  static Future<bool> sendCheckInNotification({
    required String nfcId,
    required String userName,
    String? location,
  }) async {
    return await sendNotificationByNfcId(
      nfcId: nfcId,
      title: 'Check-in Successful',
      body: 'Welcome $userName! You have successfully checked in.',
      data: {
        'type': 'check_in',
        'nfc_id': nfcId,
        'user_name': userName,
        'location': location ?? 'Main Office',
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }
}


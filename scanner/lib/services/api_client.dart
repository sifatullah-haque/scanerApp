import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/enroll_response.dart';
import '../models/verify_response.dart';
import '../services/notification_service.dart';
import '../utils/nfc_utils.dart';

/// Client for making API requests to the backend.
class ApiClient {
  static final http.Client _client = http.Client();

  /// Verifies if an NFC tag exists in the system.
  static Future<VerifyResponse> verifyTag(String nfcId) async {
    final normalizedId = NfcUtils.normalizeNfcId(nfcId);

    print('[API] Verifying tag: "$normalizedId" (original: "$nfcId")');

    final response = await _safePost(
      ApiConfig.verifyUrl(),
      body: {'nfc_id': normalizedId},
    );

    print('[API] Response: ${response.statusCode} - ${response.body}');

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final result = VerifyResponse.fromJson(data);

    print(
      '[API] Result: exists=${result.exists}, userId=${result.userId}, name=${result.name}',
    );

    // Send notification if user exists and checked in
    if (result.exists && result.userId != null && result.name != null) {
      // Send notification asynchronously (don't wait for it)
      NotificationService.sendCheckInNotification(
        nfcId: normalizedId,
        userName: result.name!,
        location: 'Main Office',
      ).catchError((e) {
        print('[API] Failed to send notification: $e');
        // Don't fail the verification if notification fails
        return false;
      });
    }

    return result;
  }

  /// Enrolls a new user with NFC tag.
  static Future<EnrollResponse> enrollUser({
    required String userId,
    required String name,
    required String nfcId,
  }) async {
    final normalizedId = NfcUtils.normalizeNfcId(nfcId);

    print('[API] Enrolling user: $userId, name: $name, nfcId: $normalizedId');

    final response = await _safePost(
      ApiConfig.enrollUrl(),
      body: {'user_id': userId, 'nfc_id': normalizedId, 'name': name},
      useFormData: false,
    );

    // Parse response body
    Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      // If JSON parsing fails, create a basic error response
      data = {
        'message': 'Failed to parse server response',
        'detail': response.body,
      };
    }

    return EnrollResponse.fromJson(data, response.statusCode);
  }

  static Future<http.Response> _safePost(
    Uri url, {
    required Map<String, dynamic> body,
    bool useFormData = true,
  }) async {
    try {
      final contentType = useFormData
          ? 'application/x-www-form-urlencoded'
          : 'application/json';

      final requestBody = useFormData
          ? body.entries
                .map(
                  (e) =>
                      '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value.toString())}',
                )
                .join('&')
          : jsonEncode(body);

      print('[API] POST $url');
      print('[API] Content-Type: $contentType');
      print('[API] Body: $requestBody');

      final response = await _client
          .post(
            url,
            headers: {
              HttpHeaders.contentTypeHeader: contentType,
              'x-api-key': ApiConfig.apiKey,
            },
            body: requestBody,
          )
          .timeout(ApiConfig.timeout);

      return response;
    } on SocketException {
      rethrow;
    } on HttpException {
      rethrow;
    }
  }
}

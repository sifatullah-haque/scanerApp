import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// API endpoints and helpers to communicate with the Raspberry Pi backend.
class ApiConfig {
  static const String baseUrl = 'http://192.168.0.193:8000';
  static const Duration timeout = Duration(seconds: 12);
  static const String apiKey = 'change_this_to_a_strong_secret';

  static Uri enrollUrl() => Uri.parse('$baseUrl/enroll');
  static Uri verifyUrl() => Uri.parse('$baseUrl/verify');
}

class VerifyResponse {
  final bool exists;
  final String? userId;
  final String? name;

  const VerifyResponse({required this.exists, this.userId, this.name});
}

class EnrollResponse {
  final bool success;
  final String message;

  const EnrollResponse({required this.success, required this.message});
}

class ApiClient {
  static final http.Client _client = http.Client();

  /// Normalizes NFC ID by removing spaces and converting to uppercase
  static String _normalizeNfcId(String nfcId) {
    return nfcId.replaceAll(' ', '').toUpperCase().trim();
  }

  static Future<VerifyResponse> verifyTag(String nfcId) async {
    // Normalize the NFC ID before sending to backend
    final normalizedId = _normalizeNfcId(nfcId);

    print(
      '[API] Verifying tag with NFC ID: "$normalizedId" (original: "$nfcId")',
    );

    final response = await _safePost(
      ApiConfig.verifyUrl(),
      body: {'nfc_id': normalizedId},
    );

    print('[API] Response status: ${response.statusCode}');
    print('[API] Response body: ${response.body}');

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final exists = (data['exists'] as bool?) ?? false;

    print(
      '[API] Verification result: exists=$exists, userId=${data['user_id']}, name=${data['name']}',
    );

    return VerifyResponse(
      exists: exists,
      userId: data['user_id'] as String?,
      name: data['name'] as String?,
    );
  }

  static Future<EnrollResponse> enrollUser({
    required String userId,
    required String name,
    required String nfcId,
  }) async {
    // Normalize the NFC ID before sending to backend
    final normalizedId = _normalizeNfcId(nfcId);

    // Send as JSON (application/json)
    final response = await _safePost(
      ApiConfig.enrollUrl(),
      body: {'user_id': userId, 'nfc_id': normalizedId, 'name': name},
      useFormData: false, // Use JSON instead of form data
    );

    final isOk = response.statusCode >= 200 && response.statusCode < 300;
    final message = isOk
        ? 'Enrollment successful'
        : 'Enrollment failed (${response.statusCode})';

    return EnrollResponse(success: isOk, message: message);
  }

  static Future<http.Response> _safePost(
    Uri url, {
    required Map<String, dynamic> body,
    bool useFormData = true,
  }) async {
    try {
      // Encode body as form data (application/x-www-form-urlencoded)
      final formData = body.entries
          .map(
            (e) =>
                '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value.toString())}',
          )
          .join('&');

      final contentType = useFormData
          ? 'application/x-www-form-urlencoded'
          : 'application/json';
      final requestBody = useFormData ? formData : jsonEncode(body);

      print('[API] POST to: $url');
      print('[API] Content-Type: $contentType');
      print('[API] Body: $requestBody');
      print('[API] Headers: x-api-key=${ApiConfig.apiKey}');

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

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response;
      }
      // Even on failure, return so caller can surface a friendly message.
      return response;
    } on SocketException {
      rethrow;
    } on HttpException {
      rethrow;
    }
  }
}

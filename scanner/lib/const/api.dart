import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// API endpoints and helpers to communicate with the Raspberry Pi backend.
class ApiConfig {
  static const String baseUrl = 'http://192.168.0.193:8000';
  static const Duration timeout = Duration(seconds: 12);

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

  static Future<VerifyResponse> verifyTag(String nfcId) async {
    final response = await _safePost(
      ApiConfig.verifyUrl(),
      body: {'nfc_id': nfcId},
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final exists = (data['exists'] as bool?) ?? false;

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
    final response = await _safePost(
      ApiConfig.enrollUrl(),
      body: {'user_id': userId, 'nfc_id': nfcId, 'name': name},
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
  }) async {
    try {
      final response = await _client
          .post(
            url,
            headers: {HttpHeaders.contentTypeHeader: 'application/json'},
            body: jsonEncode(body),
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

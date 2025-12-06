/// Response model for user enrollment API calls.
class EnrollResponse {
  final bool success;
  final String message;
  final String? detail;

  const EnrollResponse({
    required this.success,
    required this.message,
    this.detail,
  });

  factory EnrollResponse.fromJson(Map<String, dynamic> json, int statusCode) {
    final isOk = statusCode >= 200 && statusCode < 300;
    
    // Extract error detail if present (e.g., "detail": "nfc_id already enrolled")
    final detail = json['detail'] as String?;
    
    String message;
    if (isOk) {
      message = (json['message'] as String?) ?? 'Enrollment successful';
    } else {
      // Use detail if available, otherwise use message or default
      message = detail ?? 
                (json['message'] as String?) ?? 
                'Enrollment failed (${statusCode})';
    }
    
    return EnrollResponse(
      success: isOk,
      message: message,
      detail: detail,
    );
  }
}


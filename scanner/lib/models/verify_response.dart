/// Response model for tag verification API calls.
class VerifyResponse {
  final bool exists;
  final String? userId;
  final String? name;

  const VerifyResponse({
    required this.exists,
    this.userId,
    this.name,
  });

  factory VerifyResponse.fromJson(Map<String, dynamic> json) {
    return VerifyResponse(
      exists: (json['exists'] as bool?) ?? false,
      userId: json['user_id'] as String?,
      name: json['name'] as String?,
    );
  }
}


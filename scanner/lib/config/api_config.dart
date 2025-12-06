/// API configuration constants.
class ApiConfig {
  static const String baseUrl = 'http://192.168.0.193:8000';
  static const Duration timeout = Duration(seconds: 12);
  static const String apiKey = 'change_this_to_a_strong_secret';

  static Uri enrollUrl() => Uri.parse('$baseUrl/enroll');
  static Uri verifyUrl() => Uri.parse('$baseUrl/verify');
}

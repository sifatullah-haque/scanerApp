/// Firebase configuration constants.
class FirebaseConfig {
  // Firebase project ID
  static const String projectId = 'raspberrypiproject-cf0fa';
  
  // Firestore collections
  static const String usersCollection = 'users';
  static const String fcmTokensCollection = 'fcm_tokens';
  static const String checkInsCollection = 'check_ins';
  
  // Firestore field names
  static const String userIdField = 'user_id';
  static const String nfcIdField = 'nfc_id';
  static const String fcmTokenField = 'fcm_token';
  static const String timestampField = 'timestamp';
  static const String deviceIdField = 'device_id';
}


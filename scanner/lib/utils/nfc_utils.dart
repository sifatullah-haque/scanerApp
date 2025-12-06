/// Utility functions for NFC operations.
class NfcUtils {
  /// Normalizes NFC ID by removing spaces and converting to uppercase.
  static String normalizeNfcId(String nfcId) {
    return nfcId.replaceAll(' ', '').toUpperCase().trim();
  }

  /// Validates if NFC ID is not empty after normalization.
  static bool isValidNfcId(String? nfcId) {
    if (nfcId == null || nfcId.trim().isEmpty) return false;
    return normalizeNfcId(nfcId).isNotEmpty;
  }
}


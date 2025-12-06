import 'package:flutter/services.dart';

/// Handler for NFC tag detection via method channel.
class NfcHandler {
  static const MethodChannel _channel = MethodChannel(
    'com.example.scanner/nfc',
  );
  static Function(String)? onTagDetected;

  static void initialize() {
    _channel.setMethodCallHandler(_handleMethod);
  }

  static Future<void> _handleMethod(MethodCall call) async {
    if (call.method == 'onNfcTagDetected') {
      final tagId = call.arguments as String;
      onTagDetected?.call(tagId);
    }
  }

  static void setTagCallback(Function(String) callback) {
    onTagDetected = callback;
  }

  static void clearTagCallback() {
    onTagDetected = null;
  }
}

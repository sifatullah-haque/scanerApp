import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:ndef/ndef.dart' as ndef;

import '../utils/nfc_utils.dart';

/// Service for NFC operations.
class NfcService {
  /// Reads NFC tag ID.
  static Future<String?> readNfcId({
    Duration timeout = const Duration(seconds: 20),
  }) async {
    try {
      final tag = await FlutterNfcKit.poll(timeout: timeout);
      return NfcUtils.normalizeNfcId(tag.id);
    } on PlatformException catch (e) {
      if (e.code == '408' || e.message?.contains('timeout') == true) {
        throw NfcException.timeout('NFC scan timed out');
      }
      throw NfcException.unavailable(e.message ?? 'NFC unavailable');
    } catch (e) {
      throw NfcException.readFailed(e.toString());
    } finally {
      try {
        await FlutterNfcKit.finish();
      } catch (_) {
        // Ignore finish errors
      }
    }
  }

  /// Writes JSON data to NFC tag.
  static Future<void> writeNfcTag({
    required String tagId,
    required Map<String, dynamic> data,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    NFCTag? tag;

    try {
      print('[NFC Write] Starting write process...');
      print('[NFC Write] Tag ID: $tagId');
      print('[NFC Write] Data: $data');

      // Poll for NFC tag
      tag = await FlutterNfcKit.poll(timeout: timeout);
      final detectedId = NfcUtils.normalizeNfcId(tag.id);
      final expectedId = NfcUtils.normalizeNfcId(tagId);

      print('[NFC Write] Detected: $detectedId, Expected: $expectedId');

      if (detectedId != expectedId) {
        await FlutterNfcKit.finish();
        throw NfcException.tagMismatch(
          'Tag ID mismatch. Expected: $tagId, Detected: ${tag.id}',
        );
      }

      // Create JSON and validate size
      final jsonString = jsonEncode(data);
      final jsonBytes = utf8.encode(jsonString);

      if (jsonBytes.length > 500) {
        await FlutterNfcKit.finish();
        throw NfcException.dataTooLarge(
          'Data too large: ${jsonBytes.length} bytes (max 500)',
        );
      }

      // Create NDEF text record
      final textRecord = ndef.TextRecord(
        text: jsonString,
        language: 'en',
      );

      // Write to tag
      await FlutterNfcKit.writeNDEFRecords([textRecord as ndef.NDEFRecord]);
      await FlutterNfcKit.finish();

      print('[NFC Write] Success!');
    } on PlatformException catch (e) {
      try {
        await FlutterNfcKit.finish();
      } catch (_) {}
      if (e.code == '408' || e.message?.contains('timeout') == true) {
        throw NfcException.timeout('NFC write timed out');
      }
      throw NfcException.writeFailed(e.message ?? e.code);
    } catch (e) {
      try {
        await FlutterNfcKit.finish();
      } catch (_) {}
      if (e is NfcException) rethrow;
      throw NfcException.writeFailed(e.toString());
    }
  }
}

/// NFC operation exceptions.
class NfcException implements Exception {
  final String message;
  final NfcExceptionType type;

  const NfcException(this.message, this.type);

  factory NfcException.timeout(String message) =>
      NfcException(message, NfcExceptionType.timeout);

  factory NfcException.unavailable(String message) =>
      NfcException(message, NfcExceptionType.unavailable);

  factory NfcException.readFailed(String message) =>
      NfcException(message, NfcExceptionType.readFailed);

  factory NfcException.writeFailed(String message) =>
      NfcException(message, NfcExceptionType.writeFailed);

  factory NfcException.tagMismatch(String message) =>
      NfcException(message, NfcExceptionType.tagMismatch);

  factory NfcException.dataTooLarge(String message) =>
      NfcException(message, NfcExceptionType.dataTooLarge);

  @override
  String toString() => message;
}

enum NfcExceptionType {
  timeout,
  unavailable,
  readFailed,
  writeFailed,
  tagMismatch,
  dataTooLarge,
}


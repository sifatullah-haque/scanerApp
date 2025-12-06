import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:ndef/ndef.dart' as ndef;

import '../../const/api.dart';
import '../../services/nfc_handler.dart';
import '../../widgets/glass.dart';

class EnrollSection extends StatefulWidget {
  const EnrollSection({super.key});

  @override
  State<EnrollSection> createState() => _EnrollSectionState();
}

class _EnrollSectionState extends State<EnrollSection> {
  final TextEditingController _userIdController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _nfcController = TextEditingController();
  final TextEditingController _adminController = TextEditingController();

  bool _loading = false;
  bool _waitingForNfc = false;
  bool _isNfcOperationActive = false;
  EnrollResponse? _response;
  String? _error;
  String _userType = 'user'; // Default to 'user'

  @override
  void initState() {
    super.initState();
    NfcHandler.setTagCallback(_onTagDetected);
  }

  @override
  void dispose() {
    // Cancel any active NFC operations
    if (_isNfcOperationActive) {
      _isNfcOperationActive = false;
      try {
        FlutterNfcKit.finish();
      } catch (_) {}
    }
    _closeDialogSafely();
    NfcHandler.clearTagCallback();
    _userIdController.dispose();
    _nameController.dispose();
    _nfcController.dispose();
    _adminController.dispose();
    super.dispose();
  }

  void _onTagDetected(String tagId) {
    // Normalize NFC ID: remove spaces and convert to uppercase
    if (!_loading && _nfcController.text.isEmpty) {
      setState(() {
        _nfcController.text = tagId.replaceAll(' ', '').toUpperCase().trim();
      });
    }
  }

  Future<void> _scanNfc() async {
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final tag = await FlutterNfcKit.poll(
        timeout: const Duration(seconds: 20),
      );
      // Normalize NFC ID: remove spaces and convert to uppercase
      _nfcController.text = tag.id.replaceAll(' ', '').toUpperCase().trim();
    } on PlatformException catch (e) {
      setState(() => _error = e.message ?? 'NFC unavailable');
    } catch (e) {
      setState(() => _error = 'NFC read failed: $e');
    } finally {
      try {
        await FlutterNfcKit.finish();
      } catch (_) {}
      setState(() => _loading = false);
    }
  }

  Future<void> _writeToNfcTag(
    String userId,
    String name,
    String nfcId,
    String userType,
  ) async {
    NFCTag? tag;

    try {
      print('[NFC Write] Starting NFC write process...');
      print(
        '[NFC Write] Data: userId=$userId, name=$name, nfcId=$nfcId, userType=$userType',
      );

      // Check if widget is still mounted
      if (!mounted) {
        throw Exception('Widget is no longer mounted');
      }

      // Show user that they need to tap the tag
      setState(() {
        _waitingForNfc = true;
        _isNfcOperationActive = true;
        _error = null;
      });

      // Show dialog to inform user - use post frame callback to ensure context is ready
      if (mounted) {
        try {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _isNfcOperationActive) {
              _showNfcTapDialog();
            }
          });
          // Wait a bit to ensure dialog is shown
          await Future.delayed(const Duration(milliseconds: 300));
        } catch (e) {
          print('[NFC Write ERROR] Failed to show dialog: $e');
          // Continue anyway, but log the error
        }
      }

      // Verify we're still mounted before proceeding
      if (!mounted || !_isNfcOperationActive) {
        throw Exception('Operation cancelled or widget disposed');
      }

      // Poll for NFC tag - this will prompt user to tap the tag
      print('[NFC Write] Polling for NFC tag (NTAG215)...');
      print('[NFC Write] Expected NFC ID: $nfcId');
      print(
        '[NFC Write] Please tap the SAME NFC tag on the back of your device...',
      );

      tag = await FlutterNfcKit.poll(timeout: const Duration(seconds: 30));
      print(
        '[NFC Write] Tag detected: ${tag.id}, type: ${tag.type}, standard: ${tag.standard}',
      );

      // Verify that the detected tag ID matches the expected NFC ID
      // Normalize both IDs (remove spaces, convert to uppercase for comparison)
      final detectedId = tag.id.replaceAll(' ', '').toUpperCase();
      final expectedId = nfcId.replaceAll(' ', '').toUpperCase();

      print(
        '[NFC Write] Comparing IDs - Detected: $detectedId, Expected: $expectedId',
      );

      if (detectedId != expectedId) {
        print('[NFC Write ERROR] Tag ID mismatch!');
        _closeDialogSafely();
        setState(() {
          _waitingForNfc = false;
          _isNfcOperationActive = false;
        });
        try {
          await FlutterNfcKit.finish();
        } catch (_) {}
        throw Exception(
          'Tag ID mismatch!\n'
          'Expected: $nfcId\n'
          'Detected: ${tag.id}\n\n'
          'Please tap the SAME tag that you scanned earlier.',
        );
      }

      print('[NFC Write] Tag ID verified successfully!');

      // IMPORTANT: Keep tag connected - don't close dialog or finish session yet
      // The tag must remain in range during the entire write operation

      // Update dialog to show writing status
      if (mounted) {
        _updateDialogToWriting();
      }

      // Create JSON data to write to NFC tag
      final jsonData = {
        'user_id': userId,
        'nfc_id': nfcId,
        'name': name,
        'userType': userType,
      };
      final jsonString = jsonEncode(jsonData);
      final jsonBytes = utf8.encode(jsonString);

      print('[NFC Write] JSON data size: ${jsonBytes.length} bytes');
      print('[NFC Write] JSON content: $jsonString');

      // NTAG215 has 540 bytes of user memory, which is more than enough
      // Our JSON is typically 60-100 bytes, well within limits
      if (jsonBytes.length > 500) {
        _closeDialogSafely();
        throw Exception(
          'Data too large for NTAG215 (${jsonBytes.length} bytes > 500 bytes limit)',
        );
      }

      // Write NDEF message to tag as text
      // flutter_nfc_kit uses writeNDEFRecords with List<ndef.NDEFRecord>
      // Create a text NDEF record using the ndef package
      print('[NFC Write] Creating NDEF TextRecord...');
      if (jsonString.isEmpty) {
        _closeDialogSafely();
        throw Exception('JSON string is empty, cannot create NDEF record');
      }

      // Create TextRecord with explicit language code to avoid null issues
      final textRecord = ndef.TextRecord(
        text: jsonString,
        language: 'en', // Explicitly set language to avoid null
      );

      print('[NFC Write] TextRecord created successfully');
      print('[NFC Write] TextRecord text: ${textRecord.text}');
      print('[NFC Write] TextRecord encoding: ${textRecord.encoding}');
      print('[NFC Write] TextRecord language: ${textRecord.language}');

      final records = [textRecord as ndef.NDEFRecord];
      print(
        '[NFC Write] Preparing to write ${records.length} NDEF record(s)...',
      );

      // Validate records before writing
      if (records.isEmpty) {
        _closeDialogSafely();
        throw Exception('No NDEF records to write');
      }

      // Verify tag ID is valid (safety check)
      if (tag.id.isEmpty) {
        _closeDialogSafely();
        throw Exception(
          'Tag connection lost. Please keep the tag near the device and try again.',
        );
      }

      print('[NFC Write] Calling writeNDEFRecords...');
      print('[NFC Write] Tag still connected: ${tag.id}');

      try {
        await FlutterNfcKit.writeNDEFRecords(records);
        print('[NFC Write] writeNDEFRecords completed successfully');
      } catch (writeError) {
        _closeDialogSafely();
        print('[NFC Write ERROR] Write failed: $writeError');
        throw Exception(
          'Failed to write to NFC tag. Please ensure:\n'
          '1. The tag is still near the back of your device\n'
          '2. The tag is not locked or read-only\n'
          '3. The tag supports NDEF writing\n'
          '4. Try again with the tag held steady',
        );
      }

      print('[NFC Write] Finishing NFC session...');
      await FlutterNfcKit.finish();
      print('[NFC Write] NFC write completed successfully!');

      // Now close dialog and update state after successful write
      _closeDialogSafely();
      setState(() {
        _waitingForNfc = false;
      });

      setState(() {
        _isNfcOperationActive = false;
      });
    } on PlatformException catch (e) {
      print('[NFC Write ERROR] PlatformException: ${e.code} - ${e.message}');
      print('[NFC Write ERROR] Details: ${e.details}');

      // Close dialog if open
      _closeDialogSafely();
      setState(() {
        _waitingForNfc = false;
        _isNfcOperationActive = false;
      });

      try {
        await FlutterNfcKit.finish();
      } catch (finishError) {
        print('[NFC Write ERROR] Error finishing session: $finishError');
      }

      // Handle timeout specifically
      if (e.code == '408' || e.message?.contains('timeout') == true) {
        throw Exception(
          'NFC tag not detected. Please ensure:\n'
          '1. The NFC tag is near the back of your device\n'
          '2. NFC is enabled on your device\n'
          '3. The tag is not damaged\n'
          '4. Try tapping the tag again',
        );
      }

      throw Exception('NFC write failed: ${e.message ?? e.code}');
    } catch (e, stackTrace) {
      print('[NFC Write ERROR] Exception: $e');
      print('[NFC Write ERROR] Stack trace: $stackTrace');
      print(
        '[NFC Write ERROR] Tag info: ${tag != null ? "Tag ID: ${tag.id}, Type: ${tag.type}, Standard: ${tag.standard}" : "No tag detected"}',
      );

      // Close dialog if open
      _closeDialogSafely();
      setState(() {
        _waitingForNfc = false;
        _isNfcOperationActive = false;
      });

      try {
        await FlutterNfcKit.finish();
      } catch (finishError) {
        print('[NFC Write ERROR] Error finishing session: $finishError');
      }

      final errorMessage = e.toString();
      if (errorMessage.contains('null check')) {
        throw Exception(
          'NFC write failed: Null value encountered. Tag may not support NDEF writing or session was lost. Error: $e',
        );
      }
      if (errorMessage.contains('timeout') || errorMessage.contains('408')) {
        throw Exception(
          'NFC tag not detected. Please ensure:\n'
          '1. The NFC tag is near the back of your device\n'
          '2. NFC is enabled on your device\n'
          '3. The tag is not damaged\n'
          '4. Try tapping the tag again',
        );
      }
      if (errorMessage.contains('cancelled') ||
          errorMessage.contains('disposed')) {
        throw Exception('NFC operation was cancelled');
      }
      throw Exception('NFC write failed: $e');
    }
  }

  void _closeDialogSafely() {
    if (mounted) {
      try {
        final navigator = Navigator.of(context, rootNavigator: false);
        if (navigator.canPop()) {
          navigator.pop();
        }
      } catch (e) {
        print('[NFC Write] Error closing dialog: $e');
      }
    }
  }

  void _updateDialogToWriting() {
    if (!mounted) return;

    try {
      // Close the current dialog and show a new one with writing status
      final navigator = Navigator.of(context, rootNavigator: false);
      if (navigator.canPop()) {
        navigator.pop();
      }

      // Show new dialog with writing status
      showDialog(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black54,
        builder: (BuildContext dialogContext) {
          final theme = Theme.of(dialogContext);
          return PopScope(
            canPop: false,
            child: AlertDialog(
              backgroundColor: const Color(0xFF1A1F2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: theme.colorScheme.primary, width: 2),
              ),
              title: Row(
                children: [
                  Icon(Icons.edit, color: theme.colorScheme.primary, size: 28),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Writing to NFC Tag',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Please keep the tag near the device...',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.colorScheme.primary.withOpacity(0.3),
                      ),
                    ),
                    child: const Column(
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text(
                          'Writing data...',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Do not move the tag',
                          style: TextStyle(color: Colors.white60, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } catch (e) {
      print('[NFC Write] Error updating dialog: $e');
    }
  }

  void _showNfcTapDialog() {
    if (!mounted) return;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black54,
        builder: (BuildContext dialogContext) {
          final theme = Theme.of(dialogContext);
          return PopScope(
            canPop: false, // Prevent closing by back button
            child: AlertDialog(
              backgroundColor: const Color(0xFF1A1F2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: theme.colorScheme.primary, width: 2),
              ),
              title: Row(
                children: [
                  Icon(Icons.nfc, color: theme.colorScheme.primary, size: 28),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Tap NFC Tag',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: theme.colorScheme.secondary.withOpacity(0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Expected Tag ID:',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _nfcController.text.trim().isNotEmpty
                                ? _nfcController.text.trim()
                                : 'Not set',
                            style: TextStyle(
                              color: theme.colorScheme.secondary,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '⚠️ IMPORTANT: Tap the SAME NFC tag that you scanned earlier!',
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Hold the tag steady on the back of your device until it\'s detected.',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.colorScheme.primary.withOpacity(0.3),
                        ),
                      ),
                      child: const Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text(
                            'Waiting for tag...',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Keep the tag near the device',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _isNfcOperationActive = false;
                          _waitingForNfc = false;
                        });
                        try {
                          FlutterNfcKit.finish();
                        } catch (_) {}
                        Navigator.of(dialogContext).pop();
                      },
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } catch (e) {
      print('[NFC Write ERROR] Failed to show dialog: $e');
      setState(() {
        _error = 'Failed to show NFC dialog. Please try again.';
        _waitingForNfc = false;
        _isNfcOperationActive = false;
      });
    }
  }

  Future<void> _enroll() async {
    final userId = _userIdController.text.trim();
    final name = _nameController.text.trim();
    // Normalize NFC ID: remove spaces and convert to uppercase
    final nfcId = _nfcController.text.trim().replaceAll(' ', '').toUpperCase();
    final adminKey = _adminController.text.trim();

    if (userId.isEmpty || name.isEmpty || nfcId.isEmpty) {
      setState(() => _error = 'All fields are required');
      return;
    }
    if (adminKey.isEmpty) {
      setState(() => _error = 'Admin verification required');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _response = null;
    });

    try {
      print('[Enroll] Starting enrollment process...');
      print(
        '[Enroll] User ID: $userId, Name: $name, NFC ID: $nfcId, User Type: $_userType',
      );

      // Step 1: Write to NFC tag first
      print('[Enroll] Step 1: Writing to NFC tag...');
      await _writeToNfcTag(userId, name, nfcId, _userType);
      print('[Enroll] Step 1 completed: NFC tag written successfully');

      // Step 2: Send to backend (without userType)
      print('[Enroll] Step 2: Sending data to backend...');
      final response = await ApiClient.enrollUser(
        userId: userId,
        name: name,
        nfcId: nfcId,
      );
      print(
        '[Enroll] Step 2 completed: Backend response - success: ${response.success}, message: ${response.message}',
      );

      setState(() => _response = response);
      if (response.success) {
        print('[Enroll] Enrollment successful, clearing form...');
        _userIdController.clear();
        _nameController.clear();
        _nfcController.clear();
        _adminController.clear();
        _userType = 'user'; // Reset to default
      }
    } catch (e, stackTrace) {
      print('[Enroll ERROR] Exception: $e');
      print('[Enroll ERROR] Stack trace: $stackTrace');

      // Ensure dialog is closed
      _closeDialogSafely();
      setState(() {
        _isNfcOperationActive = false;
        _waitingForNfc = false;
      });

      final errorMsg = e.toString();
      String displayError;

      if (errorMsg.contains('null check')) {
        displayError =
            'NFC write failed: Tag connection lost or tag doesn\'t support writing. Please ensure the tag is still near the device and try again.';
      } else if (errorMsg.contains('timeout') ||
          errorMsg.contains('not detected') ||
          errorMsg.contains('408')) {
        displayError =
            'NFC tag not detected. Please ensure the tag is near the back of your device and NFC is enabled, then try again.';
      } else if (errorMsg.contains('NFC not available')) {
        displayError =
            'NFC is not available. Please enable NFC in your device settings.';
      } else if (errorMsg.contains('cancelled') ||
          errorMsg.contains('disposed')) {
        displayError = 'Operation was cancelled.';
      } else if (errorMsg.contains('mismatch')) {
        displayError = errorMsg.replaceAll('Exception: ', '');
      } else {
        displayError =
            'Enroll failed: ${e.toString().replaceAll('Exception: ', '')}';
      }

      if (mounted) {
        setState(() => _error = displayError);
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _isNfcOperationActive = false;
          _waitingForNfc = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GlassPanel(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.admin_panel_settings,
                color: theme.colorScheme.secondary,
                size: 24.sp,
              ),
              SizedBox(width: 12.w),
              Text(
                'Admin Panel',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 20.h),
          GlassPanel(
            padding: EdgeInsets.all(12.w),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: theme.colorScheme.secondary,
                  size: 18.sp,
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    'Fill in the form, then tap "Enroll" to write data to NFC tag and register user.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          _buildTextField(
            label: 'User ID',
            hint: 'u002',
            controller: _userIdController,
            theme: theme,
          ),
          SizedBox(height: 12.h),
          _buildTextField(
            label: 'Name',
            hint: 'Shuvra',
            controller: _nameController,
            theme: theme,
          ),
          SizedBox(height: 12.h),
          _buildTextField(
            label: 'NFC Tag ID',
            hint: 'TAG126',
            controller: _nfcController,
            theme: theme,
            suffix: IconButton(
              icon: const Icon(Icons.nfc),
              color: theme.colorScheme.primary,
              onPressed: _loading ? null : _scanNfc,
            ),
          ),
          SizedBox(height: 12.h),
          _buildUserTypeSelector(theme),
          SizedBox(height: 12.h),
          _buildTextField(
            label: 'Admin pass / scan',
            hint: 'Required for enroll',
            controller: _adminController,
            theme: theme,
            obscure: true,
          ),
          SizedBox(height: 16.h),
          ElevatedButton.icon(
            onPressed: _loading ? null : _enroll,
            icon: const Icon(Icons.save),
            label: Text(
              _loading ? 'Writing to NFC...' : 'Enroll user',
              style: theme.textTheme.bodyMedium,
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.black,
              minimumSize: Size(double.infinity, 48.h),
            ),
          ),
          SizedBox(height: 14.h),
          if (_loading && !_waitingForNfc) const CircularProgressIndicator(),
          if (_waitingForNfc)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  SizedBox(width: 12.w),
                  Text(
                    'Waiting for NFC tag...',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          if (_error != null)
            Padding(
              padding: EdgeInsets.only(top: 10.h),
              child: Text(
                _error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.redAccent,
                ),
              ),
            ),
          if (_response != null) _buildResult(theme),
        ],
      ),
    );
  }

  Widget _buildUserTypeSelector(ThemeData theme) {
    return GlassPanel(
      padding: EdgeInsets.all(12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('User Type', style: theme.textTheme.titleMedium),
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: RadioListTile<String>(
                  title: Text('User', style: theme.textTheme.bodyMedium),
                  value: 'user',
                  groupValue: _userType,
                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _userType = value);
                          }
                        },
                  activeColor: theme.colorScheme.primary,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              Expanded(
                child: RadioListTile<String>(
                  title: Text('Admin', style: theme.textTheme.bodyMedium),
                  value: 'admin',
                  groupValue: _userType,
                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _userType = value);
                          }
                        },
                  activeColor: theme.colorScheme.primary,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResult(ThemeData theme) {
    final ok = _response?.success ?? false;
    final color = ok ? Colors.greenAccent : Colors.redAccent;

    return Padding(
      padding: EdgeInsets.only(top: 10.h),
      child: GlassPanel(
        padding: EdgeInsets.all(14.w),
        child: Row(
          children: [
            Icon(
              ok ? Icons.check_circle : Icons.cancel,
              color: color,
              size: 20.sp,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                _response?.message ?? '',
                style: theme.textTheme.bodyMedium?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required ThemeData theme,
    bool obscure = false,
    Widget? suffix,
  }) {
    return GlassPanel(
      padding: EdgeInsets.all(12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.titleMedium),
          SizedBox(height: 6.h),
          TextField(
            controller: controller,
            style: theme.textTheme.bodyMedium,
            obscureText: obscure,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: theme.textTheme.bodySmall,
              suffixIcon: suffix,
              filled: true,
              fillColor: Colors.white.withOpacity(0.04),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.white24),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.colorScheme.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

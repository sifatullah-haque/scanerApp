import 'package:flutter/material.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../models/enroll_response.dart';
import '../../services/api_client.dart';
import '../../services/nfc_handler.dart';
import '../../services/nfc_service.dart';
import '../../utils/nfc_utils.dart';
import '../../widgets/enrollment_dialog.dart';
import '../../widgets/form_field.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/nfc_dialog.dart';

class EnrollPage extends StatefulWidget {
  const EnrollPage({super.key});

  @override
  State<EnrollPage> createState() => _EnrollPageState();
}

class _EnrollPageState extends State<EnrollPage> {
  final TextEditingController _userIdController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _nfcController = TextEditingController();
  final TextEditingController _adminController = TextEditingController();

  bool _loading = false;
  bool _waitingForNfc = false;
  bool _isNfcOperationActive = false;
  EnrollResponse? _response;
  String? _error;
  String _userType = 'user';

  @override
  void initState() {
    super.initState();
    NfcHandler.setTagCallback(_onTagDetected);
  }

  @override
  void dispose() {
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
    if (!_loading && _nfcController.text.isEmpty) {
      setState(() {
        _nfcController.text = NfcUtils.normalizeNfcId(tagId);
      });
    }
  }

  Future<void> _scanNfc() async {
    if (!mounted) return;

    setState(() {
      _error = null;
      _loading = true;
    });

    try {
      final tagId = await NfcService.readNfcId();
      if (mounted && tagId != null) {
        setState(() {
          _nfcController.text = tagId;
        });
      }
    } on NfcException catch (e) {
      if (mounted) {
        setState(() => _error = _getNfcErrorMessage(e));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'NFC read failed: ${e.toString().replaceAll('Exception: ', '')}');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String _getNfcErrorMessage(NfcException e) {
    switch (e.type) {
      case NfcExceptionType.timeout:
        return 'NFC scan timed out. Please ensure the tag is near the device and try again.';
      case NfcExceptionType.unavailable:
        return 'NFC is not available. Please enable NFC in your device settings.';
      default:
        return 'NFC read failed: ${e.message}';
    }
  }

  Future<void> _writeToNfcTag(
    String userId,
    String name,
    String nfcId,
    String userType,
  ) async {
    if (!mounted) return;

    try {
      print('[Enroll] Starting NFC write process...');

      setState(() {
        _waitingForNfc = true;
        _isNfcOperationActive = true;
        _error = null;
      });

      // Show dialog for tag detection
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _isNfcOperationActive) {
            _showNfcTapDialog(nfcId);
          }
        });
        await Future.delayed(const Duration(milliseconds: 300));
      }

      if (!mounted || !_isNfcOperationActive) {
        throw Exception('Operation cancelled');
      }

      // Write to NFC tag (service handles tag detection and writing)
      await NfcService.writeNfcTag(
        tagId: nfcId,
        data: {
          'user_id': userId,
          'nfc_id': nfcId,
          'name': name,
          'userType': userType,
        },
      );

      _closeDialogSafely();
      if (mounted) {
        setState(() {
          _waitingForNfc = false;
          _isNfcOperationActive = false;
        });
      }
    } on NfcException catch (e) {
      _closeDialogSafely();
      if (mounted) {
        setState(() {
          _waitingForNfc = false;
          _isNfcOperationActive = false;
        });
      }
      throw Exception(_getWriteErrorMessage(e, nfcId));
    } catch (e) {
      _closeDialogSafely();
      if (mounted) {
        setState(() {
          _waitingForNfc = false;
          _isNfcOperationActive = false;
        });
      }
      rethrow;
    }
  }

  String _getWriteErrorMessage(NfcException e, String nfcId) {
    switch (e.type) {
      case NfcExceptionType.timeout:
        return 'NFC tag not detected. Please ensure:\n'
            '1. The NFC tag is near the back of your device\n'
            '2. NFC is enabled on your device\n'
            '3. Try tapping the tag again';
      case NfcExceptionType.tagMismatch:
        return 'Tag ID mismatch!\n'
            'Expected: $nfcId\n'
            'Please tap the SAME tag that you scanned earlier.';
      case NfcExceptionType.dataTooLarge:
        return 'Data too large for NFC tag. Please reduce the data size.';
      case NfcExceptionType.writeFailed:
        return 'Failed to write to NFC tag. Please ensure:\n'
            '1. The tag is still near the back of your device\n'
            '2. The tag is not locked or read-only\n'
            '3. The tag supports NDEF writing';
      default:
        return 'NFC write failed: ${e.message}';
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
        print('[Enroll] Error closing dialog: $e');
      }
    }
  }

  void _showNfcTapDialog(String nfcId) {
    if (!mounted) return;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black54,
        builder: (context) => NfcDialog(
          title: 'Tap NFC Tag',
          message: 'Hold the tag steady on the back of your device until it\'s detected.',
          isWriting: false,
          expectedTagId: nfcId,
          onCancel: () {
            setState(() {
              _isNfcOperationActive = false;
              _waitingForNfc = false;
            });
            try {
              FlutterNfcKit.finish();
            } catch (_) {}
            Navigator.of(context).pop();
          },
        ),
      );
    } catch (e) {
      print('[Enroll] Error showing dialog: $e');
      if (mounted) {
        setState(() {
          _error = 'Failed to show NFC dialog. Please try again.';
          _waitingForNfc = false;
          _isNfcOperationActive = false;
        });
      }
    }
  }

  Future<void> _enroll() async {
    if (!mounted) return;

    final userId = _userIdController.text.trim();
    final name = _nameController.text.trim();
    final nfcId = NfcUtils.normalizeNfcId(_nfcController.text.trim());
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
      // Step 1: Write to NFC tag
      await _writeToNfcTag(userId, name, nfcId, _userType);

      // Step 2: Send to backend
      final response = await ApiClient.enrollUser(
        userId: userId,
        name: name,
        nfcId: nfcId,
      );

      if (mounted) {
        setState(() => _response = response);
        
        // Show dialog based on result
        if (response.success) {
          // Clear form on success
          _userIdController.clear();
          _nameController.clear();
          _nfcController.clear();
          _adminController.clear();
          _userType = 'user';
          
          // Show success dialog
          await EnrollmentDialog.showSuccess(
            context,
            message: response.message,
          );
        } else {
          // Show error dialog with details
          await EnrollmentDialog.showError(
            context,
            message: response.message,
            detail: response.detail,
          );
        }
      }
    } catch (e) {
      _closeDialogSafely();
      if (mounted) {
        setState(() {
          _isNfcOperationActive = false;
          _waitingForNfc = false;
        });
        final errorMsg = e.toString();
        String displayError;

        if (errorMsg.contains('timeout') || errorMsg.contains('not detected')) {
          displayError = 'NFC tag not detected. Please ensure the tag is near the back of your device and NFC is enabled, then try again.';
        } else if (errorMsg.contains('mismatch')) {
          displayError = errorMsg.replaceAll('Exception: ', '');
        } else if (errorMsg.contains('cancelled') || errorMsg.contains('disposed')) {
          displayError = 'Operation was cancelled.';
        } else {
          displayError = 'Enroll failed: ${errorMsg.replaceAll('Exception: ', '')}';
        }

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
          FormFieldWidget(
            label: 'User ID',
            hint: 'u002',
            controller: _userIdController,
          ),
          SizedBox(height: 12.h),
          FormFieldWidget(
            label: 'Name',
            hint: 'Shuvra',
            controller: _nameController,
          ),
          SizedBox(height: 12.h),
          FormFieldWidget(
            label: 'NFC Tag ID',
            hint: 'TAG126',
            controller: _nfcController,
            suffix: IconButton(
              icon: const Icon(Icons.nfc),
              color: theme.colorScheme.primary,
              onPressed: _loading ? null : _scanNfc,
            ),
          ),
          SizedBox(height: 12.h),
          _buildUserTypeSelector(theme),
          SizedBox(height: 12.h),
          FormFieldWidget(
            label: 'Admin pass / scan',
            hint: 'Required for enroll',
            controller: _adminController,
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
          if (_loading && !_waitingForNfc) const LoadingIndicator(),
          if (_waitingForNfc)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const LoadingIndicator(),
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
}


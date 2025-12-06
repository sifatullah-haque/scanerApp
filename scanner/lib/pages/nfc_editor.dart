import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../const/api.dart';
import '../services/nfc_handler.dart';
import '../widgets/glass.dart';

class NfcEditorPage extends StatefulWidget {
  const NfcEditorPage({super.key, this.isEditing = false});

  final bool isEditing;

  @override
  State<NfcEditorPage> createState() => _NfcEditorPageState();
}

class _NfcEditorPageState extends State<NfcEditorPage> {
  final TextEditingController _userIdController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _nfcController = TextEditingController();
  final TextEditingController _adminController = TextEditingController();

  bool _loading = false;
  bool _isNfcOperationActive = false;
  EnrollResponse? _response;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Listen for NFC tags detected via foreground dispatch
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
    NfcHandler.clearTagCallback();
    _userIdController.dispose();
    _nameController.dispose();
    _nfcController.dispose();
    _adminController.dispose();
    super.dispose();
  }

  void _onTagDetected(String tagId) {
    // Automatically fill NFC ID when tag is detected
    // Normalize: remove spaces and convert to uppercase
    if (!_loading && _nfcController.text.isEmpty) {
      setState(() {
        _nfcController.text = tagId.replaceAll(' ', '').toUpperCase().trim();
      });
    }
  }

  Future<void> _scanNfc() async {
    if (!mounted) return;

    setState(() {
      _error = null;
      _loading = true;
      _isNfcOperationActive = true;
    });

    try {
      if (!mounted) return;

      final tag = await FlutterNfcKit.poll(
        timeout: const Duration(seconds: 20),
      );

      if (mounted) {
        // Normalize NFC ID: remove spaces and convert to uppercase
        _nfcController.text = tag.id.replaceAll(' ', '').toUpperCase().trim();
      }
    } on PlatformException catch (e) {
      if (mounted) {
        String errorMsg = 'NFC unavailable';
        if (e.code == '408' || e.message?.contains('timeout') == true) {
          errorMsg =
              'NFC scan timed out. Please ensure:\n'
              '1. The NFC tag is near the back of your device\n'
              '2. NFC is enabled on your device\n'
              '3. Try tapping the tag again';
        } else if (e.message != null && e.message!.isNotEmpty) {
          errorMsg = e.message!;
        }
        setState(() => _error = errorMsg);
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = e.toString();
        String displayError;
        if (errorMsg.contains('timeout')) {
          displayError = 'NFC scan timed out. Please try again.';
        } else if (errorMsg.contains('not available')) {
          displayError =
              'NFC is not available. Please enable NFC in your device settings.';
        } else {
          displayError =
              'NFC read failed: ${e.toString().replaceAll('Exception: ', '')}';
        }
        setState(() => _error = displayError);
      }
    } finally {
      try {
        await FlutterNfcKit.finish();
      } catch (_) {}
      if (mounted) {
        setState(() {
          _loading = false;
          _isNfcOperationActive = false;
        });
      }
    }
  }

  Future<void> _enroll() async {
    if (!mounted) return;

    final userId = _userIdController.text.trim();
    final name = _nameController.text.trim();
    // Normalize NFC ID: remove spaces and convert to uppercase
    final nfcId = _nfcController.text.trim().replaceAll(' ', '').toUpperCase();
    final adminKey = _adminController.text.trim();

    if (userId.isEmpty || name.isEmpty || nfcId.isEmpty) {
      if (mounted) {
        setState(() => _error = 'All fields are required');
      }
      return;
    }
    if (adminKey.isEmpty) {
      if (mounted) {
        setState(() => _error = 'Admin verification required');
      }
      return;
    }

    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
      _response = null;
    });

    try {
      final response = await ApiClient.enrollUser(
        userId: userId,
        name: name,
        nfcId: nfcId,
      );

      if (mounted) {
        setState(() => _response = response);
        if (response.success) {
          // Clear form on success
          _userIdController.clear();
          _nameController.clear();
          _nfcController.clear();
          _adminController.clear();
        }
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = e.toString();
        String displayError;

        if (errorMsg.contains('timeout') || errorMsg.contains('408')) {
          displayError =
              'Request timed out. Please check your internet connection and try again.';
        } else if (errorMsg.contains('network') ||
            errorMsg.contains('connection')) {
          displayError =
              'Network error. Please check your internet connection and try again.';
        } else if (errorMsg.contains('401') ||
            errorMsg.contains('unauthorized')) {
          displayError =
              'Authentication failed. Please check your admin credentials.';
        } else if (errorMsg.contains('403') || errorMsg.contains('forbidden')) {
          displayError = 'Access denied. Please check your admin credentials.';
        } else {
          displayError =
              'Enroll failed: ${errorMsg.replaceAll('Exception: ', '')}';
        }

        setState(() => _error = displayError);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.isEditing;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit NFC Card' : 'Enroll User')),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D111A), Color(0xFF0E1C2C)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16.w),
            child: Column(
              children: [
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
                          'Tap the NFC icon next to "NFC Tag ID" to scan. Keep the app open while scanning.',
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
                    _loading
                        ? 'Working...'
                        : isEdit
                        ? 'Save changes'
                        : 'Enroll user',
                    style: theme.textTheme.bodyMedium,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: Colors.black,
                    minimumSize: Size(double.infinity, 48.h),
                  ),
                ),
                SizedBox(height: 14.h),
                if (_loading) const CircularProgressIndicator(),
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
          ),
        ),
      ),
    );
  }

  Widget _buildResult(ThemeData theme) {
    final ok = _response?.success ?? false;
    final color = ok ? Colors.greenAccent : Colors.redAccent;

    return GlassPanel(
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

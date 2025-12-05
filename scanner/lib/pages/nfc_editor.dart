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
    NfcHandler.clearTagCallback();
    _userIdController.dispose();
    _nameController.dispose();
    _nfcController.dispose();
    _adminController.dispose();
    super.dispose();
  }

  void _onTagDetected(String tagId) {
    // Automatically fill NFC ID when tag is detected
    if (!_loading && _nfcController.text.isEmpty) {
      setState(() {
        _nfcController.text = tagId;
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
      _nfcController.text = tag.id;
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

  Future<void> _enroll() async {
    final userId = _userIdController.text.trim();
    final name = _nameController.text.trim();
    final nfcId = _nfcController.text.trim();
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
    });

    try {
      final response = await ApiClient.enrollUser(
        userId: userId,
        name: name,
        nfcId: nfcId,
      );
      setState(() => _response = response);
    } catch (e) {
      setState(() => _error = 'Enroll failed: $e');
    } finally {
      setState(() => _loading = false);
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

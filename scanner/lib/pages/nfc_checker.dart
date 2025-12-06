import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../const/api.dart';
import '../services/nfc_handler.dart';
import '../widgets/glass.dart';

class NfcCheckerPage extends StatefulWidget {
  const NfcCheckerPage({super.key});

  @override
  State<NfcCheckerPage> createState() => _NfcCheckerPageState();
}

class _NfcCheckerPageState extends State<NfcCheckerPage> {
  final TextEditingController _manualController = TextEditingController();
  VerifyResponse? _result;
  bool _loading = false;
  String? _nfcId;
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
    _manualController.dispose();
    super.dispose();
  }

  void _onTagDetected(String tagId) {
    // Automatically verify when tag is detected
    if (!_loading) {
      _scanAndVerify(manualId: tagId);
    }
  }

  Future<void> _scanAndVerify({String? manualId}) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    String? tagId = manualId?.trim().isNotEmpty == true
        ? manualId!.trim().replaceAll(' ', '').toUpperCase()
        : null;

    if (tagId == null) {
      tagId = await _readNfcId();
    }

    if (tagId == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      final response = await ApiClient.verifyTag(tagId);
      setState(() {
        _nfcId = tagId;
        _result = response;
      });
    } catch (e) {
      setState(() {
        _error = 'Unable to verify: $e';
      });
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<String?> _readNfcId() async {
    try {
      final tag = await FlutterNfcKit.poll(
        timeout: const Duration(seconds: 20),
      );
      // Normalize NFC ID: remove spaces and convert to uppercase
      return tag.id.replaceAll(' ', '').toUpperCase().trim();
    } on PlatformException catch (e) {
      setState(() => _error = e.message ?? 'NFC not available');
      return null;
    } catch (e) {
      setState(() => _error = 'NFC read failed: $e');
      return null;
    } finally {
      try {
        await FlutterNfcKit.finish();
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final exists = _result?.exists == true;

    return Scaffold(
      appBar: AppBar(title: const Text('Verify User')),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D111A), Color(0xFF0C1A2E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlassPanel(
                  padding: EdgeInsets.all(12.w),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: theme.colorScheme.primary,
                        size: 18.sp,
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          'Press "Scan NFC" first, then tap your NFC card. This keeps the app active.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  'Or enter the NFC ID manually below.',
                  style: theme.textTheme.bodySmall,
                ),
                SizedBox(height: 14.h),
                GlassPanel(
                  padding: EdgeInsets.all(14.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Manual NFC ID', style: theme.textTheme.titleMedium),
                      SizedBox(height: 8.h),
                      TextField(
                        controller: _manualController,
                        style: theme.textTheme.bodyMedium,
                        decoration: InputDecoration(
                          hintText: 'e.g. TAG126',
                          hintStyle: theme.textTheme.bodySmall,
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.04),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.white24),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 10.h),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _loading
                                  ? null
                                  : () => _scanAndVerify(
                                      manualId: _manualController.text,
                                    ),
                              icon: const Icon(Icons.search),
                              label: Text(
                                'Verify with ID',
                                style: theme.textTheme.bodyMedium,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colorScheme.secondary,
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(vertical: 12.h),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                ElevatedButton.icon(
                  onPressed: _loading ? null : () => _scanAndVerify(),
                  icon: const Icon(Icons.nfc),
                  label: Text(
                    _loading ? 'Scanning...' : 'Scan NFC to Verify',
                    style: theme.textTheme.bodyMedium,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: Colors.black,
                    minimumSize: Size(double.infinity, 48.h),
                  ),
                ),
                SizedBox(height: 16.h),
                if (_loading) ...[
                  const Center(child: CircularProgressIndicator()),
                  SizedBox(height: 12.h),
                ],
                _buildResultCard(theme, exists),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultCard(ThemeData theme, bool exists) {
    if (_result == null && _error == null) {
      return GlassPanel(
        padding: EdgeInsets.all(14.w),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.white70, size: 18.sp),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                'Result will appear here after a scan.',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      );
    }

    final color = exists ? Colors.greenAccent : Colors.redAccent;
    final title = exists ? 'Attendance accepted' : 'Invalid card';
    final subtitle = exists
        ? 'User ${_result?.name ?? 'Unknown'} (${_result?.userId ?? '-'})'
        : 'Card $_nfcId is not recognized.';

    return GlassPanel(
      padding: EdgeInsets.all(16.w),
      child: Row(
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.12),
            ),
            child: Icon(
              exists ? Icons.check_circle : Icons.cancel,
              color: color,
              size: 22.sp,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(color: color),
                ),
                SizedBox(height: 4.h),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

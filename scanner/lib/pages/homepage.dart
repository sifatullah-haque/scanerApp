import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../const/api.dart';
import '../services/nfc_handler.dart';
import '../widgets/glass.dart';
import 'admin/enroll_section.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _showScanSection = false;
  bool _showAdminSection = false;

  // Scan & Verify state
  final TextEditingController _manualController = TextEditingController();
  VerifyResponse? _verifyResult;
  bool _scanLoading = false;
  String? _nfcId;
  String? _scanError;

  @override
  void initState() {
    super.initState();
    NfcHandler.setTagCallback(_onTagDetected);
  }

  @override
  void dispose() {
    NfcHandler.clearTagCallback();
    _manualController.dispose();
    super.dispose();
  }

  void _onTagDetected(String tagId) {
    if (_showScanSection && !_scanLoading) {
      _scanAndVerify(manualId: tagId);
    }
  }

  Future<void> _scanAndVerify({String? manualId}) async {
    setState(() {
      _scanLoading = true;
      _scanError = null;
    });

    String? tagId = manualId?.trim().isNotEmpty == true
        ? manualId!.trim().replaceAll(' ', '').toUpperCase()
        : null;

    if (tagId == null) {
      tagId = await _readNfcId();
    }

    if (tagId == null) {
      setState(() => _scanLoading = false);
      return;
    }

    try {
      final response = await ApiClient.verifyTag(tagId);
      setState(() {
        _nfcId = tagId;
        _verifyResult = response;
      });
    } catch (e) {
      setState(() {
        _scanError = 'Unable to verify: $e';
      });
    } finally {
      setState(() => _scanLoading = false);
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
      setState(() => _scanError = e.message ?? 'NFC not available');
      return null;
    } catch (e) {
      setState(() => _scanError = 'NFC read failed: $e');
      return null;
    } finally {
      try {
        await FlutterNfcKit.finish();
      } catch (_) {}
    }
  }

  void _openAdminSection() {
    setState(() {
      _showAdminSection = !_showAdminSection;
      if (_showAdminSection) {
        _showScanSection = false;
      }
    });
  }

  void _toggleScanSection() {
    setState(() {
      _showScanSection = !_showScanSection;
      if (_showScanSection) {
        _showAdminSection = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('NFC Attendance'),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 12.w),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white.withOpacity(0.06),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                'API: ${ApiConfig.baseUrl}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAdminSection,
        icon: Icon(
          _showAdminSection ? Icons.close : Icons.admin_panel_settings,
        ),
        label: Text(_showAdminSection ? 'Close Admin' : 'Admin'),
        backgroundColor: theme.colorScheme.secondary,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D111A), Color(0xFF0A1322)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 12.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nice Header
                _buildHeader(theme),
                SizedBox(height: 24.h),

                // Scan & Verify Section
                GlassButton(
                  title: 'Scan & Verify',
                  subtitle: 'Read NFC card and confirm if user exists',
                  icon: Icons.verified_user,
                  onTap: _toggleScanSection,
                  color: theme.colorScheme.primary,
                ),
                if (_showScanSection) ...[
                  SizedBox(height: 16.h),
                  _buildScanSection(theme),
                ],

                // Admin Section
                if (_showAdminSection) ...[
                  SizedBox(height: 16.h),
                  _buildAdminSection(theme),
                ],

                SizedBox(height: 80.h), // Space for FAB
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 56.w,
              height: 56.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withOpacity(0.7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withOpacity(0.3),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(Icons.nfc, color: Colors.white, size: 28.sp),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NFC Attendance',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    'Manage attendance with NFC cards',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildScanSection(ThemeData theme) {
    final exists = _verifyResult?.exists == true;

    return GlassPanel(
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
                    'Press "Scan NFC" first, then tap your NFC card. Or enter the ID manually.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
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
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: theme.colorScheme.primary),
                    ),
                  ),
                ),
                SizedBox(height: 10.h),
                ElevatedButton.icon(
                  onPressed: _scanLoading
                      ? null
                      : () => _scanAndVerify(manualId: _manualController.text),
                  icon: const Icon(Icons.search),
                  label: Text(
                    'Verify with ID',
                    style: theme.textTheme.bodyMedium,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.secondary,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    minimumSize: Size(double.infinity, 48.h),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          ElevatedButton.icon(
            onPressed: _scanLoading ? null : () => _scanAndVerify(),
            icon: const Icon(Icons.nfc),
            label: Text(
              _scanLoading ? 'Scanning...' : 'Scan NFC to Verify',
              style: theme.textTheme.bodyMedium,
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.black,
              minimumSize: Size(double.infinity, 48.h),
            ),
          ),
          SizedBox(height: 16.h),
          if (_scanLoading) ...[
            const Center(child: CircularProgressIndicator()),
            SizedBox(height: 12.h),
          ],
          _buildVerifyResultCard(theme, exists),
          if (_scanError != null)
            Padding(
              padding: EdgeInsets.only(top: 10.h),
              child: Text(
                _scanError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.redAccent,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVerifyResultCard(ThemeData theme, bool exists) {
    if (_verifyResult == null && _scanError == null) {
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
        ? 'User ${_verifyResult?.name ?? 'Unknown'} (${_verifyResult?.userId ?? '-'})'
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

  Widget _buildAdminSection(ThemeData theme) {
    return const EnrollSection();
  }
}

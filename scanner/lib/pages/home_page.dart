import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../config/api_config.dart';
import '../models/verify_response.dart';
import '../pages/admin/enroll_page.dart';
import '../services/api_client.dart';
import '../services/nfc_handler.dart';
import '../services/nfc_service.dart';
import '../utils/nfc_utils.dart';
import '../widgets/form_field.dart';
import '../widgets/glass_panel.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/nfc_scanner_button.dart';
import '../widgets/result_card.dart';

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
    if (!mounted) return;

    setState(() {
      _scanLoading = true;
      _scanError = null;
      _verifyResult = null;
    });

    try {
      String? tagId = manualId?.trim().isNotEmpty == true
          ? NfcUtils.normalizeNfcId(manualId!)
          : null;

      if (tagId == null) {
        tagId = await NfcService.readNfcId();
      }

      if (tagId == null || !mounted) return;

      final response = await ApiClient.verifyTag(tagId);

      if (mounted) {
        setState(() {
          _nfcId = tagId;
          _verifyResult = response;
        });
      }
    } on NfcException catch (e) {
      if (mounted) {
        setState(() {
          _scanError = _getNfcErrorMessage(e);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _scanError =
              'Unable to verify: ${e.toString().replaceAll('Exception: ', '')}';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _scanLoading = false);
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

  void _toggleAdminSection() {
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
        onPressed: _toggleAdminSection,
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
                _buildHeader(theme),
                SizedBox(height: 24.h),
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
                if (_showAdminSection) ...[
                  SizedBox(height: 16.h),
                  const EnrollPage(),
                ],
                SizedBox(height: 80.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Row(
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
          FormFieldWidget(
            label: 'Manual NFC ID',
            hint: 'e.g. TAG126',
            controller: _manualController,
          ),
          SizedBox(height: 10.h),
          ElevatedButton.icon(
            onPressed: _scanLoading
                ? null
                : () => _scanAndVerify(manualId: _manualController.text),
            icon: const Icon(Icons.search),
            label: Text('Verify with ID', style: theme.textTheme.bodyMedium),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.secondary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: 12.h),
              minimumSize: Size(double.infinity, 48.h),
            ),
          ),
          SizedBox(height: 14.h),
          NfcScannerButton(
            onPressed: () => _scanAndVerify(),
            isLoading: _scanLoading,
            label: 'Scan NFC to Verify',
          ),
          SizedBox(height: 16.h),
          if (_scanLoading) ...[
            const LoadingIndicator(message: 'Verifying...'),
            SizedBox(height: 12.h),
          ],
          _buildVerifyResult(theme, exists),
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

  Widget _buildVerifyResult(ThemeData theme, bool exists) {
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

    if (_verifyResult == null) return const SizedBox.shrink();

    return ResultCard(
      isSuccess: exists,
      title: exists ? 'Attendance accepted' : 'Invalid card',
      subtitle: exists
          ? 'User ${_verifyResult?.name ?? 'Unknown'} (${_verifyResult?.userId ?? '-'})'
          : 'Card $_nfcId is not recognized.',
    );
  }
}

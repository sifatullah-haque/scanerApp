import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Reusable NFC scanner button widget.
class NfcScannerButton extends StatelessWidget {
  const NfcScannerButton({
    super.key,
    required this.onPressed,
    required this.isLoading,
    this.label,
  });

  final VoidCallback? onPressed;
  final bool isLoading;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ElevatedButton.icon(
      onPressed: isLoading ? null : onPressed,
      icon: Icon(isLoading ? Icons.hourglass_empty : Icons.nfc),
      label: Text(
        isLoading ? 'Scanning...' : (label ?? 'Scan NFC'),
        style: theme.textTheme.bodyMedium,
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.black,
        minimumSize: Size(double.infinity, 48.h),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../widgets/glass_panel.dart';

/// Dialog for showing enrollment success or error messages.
class EnrollmentDialog extends StatelessWidget {
  const EnrollmentDialog({
    super.key,
    required this.isSuccess,
    required this.title,
    required this.message,
    this.detail,
  });

  final bool isSuccess;
  final String title;
  final String message;
  final String? detail;

  static Future<void> showSuccess(
    BuildContext context, {
    required String message,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => EnrollmentDialog(
        isSuccess: true,
        title: 'Enrollment Successful',
        message: message,
      ),
    );
  }

  static Future<void> showError(
    BuildContext context, {
    required String message,
    String? detail,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => EnrollmentDialog(
        isSuccess: false,
        title: 'Enrollment Failed',
        message: message,
        detail: detail,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = isSuccess ? Colors.greenAccent : Colors.redAccent;
    final icon = isSuccess ? Icons.check_circle : Icons.error;

    return PopScope(
      canPop: true,
      child: AlertDialog(
        backgroundColor: const Color(0xFF1A1F2E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: color, width: 2),
        ),
        title: Row(
          children: [
            Icon(icon, color: color, size: 28.sp),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
              if (detail != null && detail!.isNotEmpty) ...[
                SizedBox(height: 12.h),
                GlassPanel(
                  padding: EdgeInsets.all(12.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Details:',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        detail!,
                        style: TextStyle(
                          color: color,
                          fontSize: 13,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'OK',
              style: TextStyle(color: color),
            ),
          ),
        ],
      ),
    );
  }
}


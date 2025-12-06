import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Custom loading indicator with optional message.
class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key, this.message, this.size});

  final String? message;
  final double? size;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size ?? 24.w,
          height: size ?? 24.w,
          child: const CircularProgressIndicator(strokeWidth: 2.5),
        ),
        if (message != null) ...[
          SizedBox(height: 12.h),
          Text(
            message!,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.white70),
          ),
        ],
      ],
    );
  }
}

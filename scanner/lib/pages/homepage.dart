import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../const/api.dart';
import '../widgets/glass.dart';
import 'nfc_checker.dart';
import 'nfc_editor.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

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
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D111A), Color(0xFF0A1322)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 12.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Connect to Raspberry Pi and manage NFC attendance.',
                  style: theme.textTheme.bodySmall,
                ),
                SizedBox(height: 14.h),
                GlassPanel(
                  padding: EdgeInsets.all(16.w),
                  child: Row(
                    children: [
                      Container(
                        width: 46.w,
                        height: 46.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.primary.withOpacity(0.18),
                        ),
                        child: Icon(
                          Icons.wifi,
                          color: theme.colorScheme.primary,
                          size: 20.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Local Network',
                              style: theme.textTheme.titleMedium,
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              'Ensure the phone is on the same Wi‑Fi/LAN as the Raspberry Pi.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.h),
                GlassButton(
                  title: 'Scan & Verify',
                  subtitle: 'Read NFC card and confirm if user exists',
                  icon: Icons.verified_user,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const NfcCheckerPage()),
                  ),
                  color: theme.colorScheme.primary,
                ),
                SizedBox(height: 12.h),
                GlassButton(
                  title: 'Enroll / Update',
                  subtitle: 'Admin can register or update NFC tags',
                  icon: Icons.badge_outlined,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const NfcEditorPage()),
                  ),
                  color: theme.colorScheme.secondary,
                ),
                SizedBox(height: 12.h),
                GlassButton(
                  title: 'Change Tag',
                  subtitle: 'Edit a card and save back to Raspberry Pi',
                  icon: Icons.edit_note,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NfcEditorPage(isEditing: true),
                    ),
                  ),
                  color: Colors.amber,
                ),
                const Spacer(),
                Text(
                  'Tip: keep text sizes small (10/12/14) for a clean, dense UI.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

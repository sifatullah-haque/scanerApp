// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:scanner/main.dart';

void main() {
  testWidgets('App loads and shows homepage', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ScannerApp());
    await tester.pumpAndSettle();

    // Verify that the homepage loads with expected content
    expect(find.text('NFC Attendance'), findsOneWidget);
    expect(find.text('Scan & Verify'), findsOneWidget);
    expect(find.text('Enroll / Update'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:waitless/core/widgets/under_development_screen.dart';
import 'package:waitless/main.dart';

void main() {
  testWidgets('WaitLessApp always opens on login screen with quick-fill buttons', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'waitless_auth_token': 'stale-token',
      'waitless_user_json':
          '{"id":"1","name":"Old","email":"old@example.com","phone":"123"}',
    });
    await tester.pumpWidget(const WaitLessApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Test Credentials (Tap to Auto-Fill)'), findsOneWidget);

    final doctorBtn = find.widgetWithText(OutlinedButton, 'Doctor');
    await tester.ensureVisible(doctorBtn);
    await tester.tap(doctorBtn);
    await tester.pumpAndSettle();
    expect(find.text('doctor@waitless.com'), findsOneWidget);

    final createBtn = find.text('New to WaitLess? Create an account');
    await tester.ensureVisible(createBtn);
    await tester.tap(createBtn);
    await tester.pumpAndSettle();

    expect(find.text('Patient'), findsOneWidget);
    expect(find.text('Doctor'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Create Patient Account'), findsOneWidget);

    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    expect(find.text('Create Hospital Admin'), findsOneWidget);
    expect(find.text('Hospital Name'), findsOneWidget);
  });

  testWidgets('UnderDevelopmentScreen renders title and message', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: UnderDevelopmentScreen(
          title: 'Admin Portal',
          heading: 'Admin Portal Under Development',
        ),
      ),
    );

    expect(find.text('Admin Portal'), findsOneWidget);
    expect(find.text('Admin Portal Under Development'), findsOneWidget);
  });
}

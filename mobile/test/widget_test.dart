import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:waitless/core/widgets/under_development_screen.dart';
import 'package:waitless/main.dart';

void main() {
  testWidgets('WaitLessApp renders login screen and 3-role registration', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const WaitLessApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);

    await tester.tap(find.text('New to WaitLess? Create an account'));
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

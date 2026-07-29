import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_otp_input/premium_otp_input.dart';

void main() {
  testWidgets('LiquidOtpInput can be created with default length of 4', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LiquidOtpInput(),
        ),
      ),
    );

    expect(find.byType(LiquidOtpInput), findsOneWidget);
  });

  testWidgets('LiquidOtpInput can be customized with various styling params', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LiquidOtpInput(
            length: 5,
            boxHeight: 72.0,
            spacing: 16.0,
            borderRadius: 12.0,
            inactiveBorderColor: Colors.grey,
            activeBorderColor: Colors.blue,
            completedFillColor: Colors.blue,
            errorColor: Colors.red,
            successColor: Colors.green,
            boxBackgroundColor: Colors.black12,
          ),
        ),
      ),
    );

    expect(find.byType(LiquidOtpInput), findsOneWidget);
  });

  testWidgets('LiquidOtpVerificationView renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiquidOtpVerificationView(
            length: 4,
            headingText: 'Enter Code',
            subtitleText: 'Check your phone',
            bodyText: 'Code is required',
            successBodyText: 'Code verified!',
          ),
        ),
      ),
    );

    expect(find.text('Enter Code'), findsOneWidget);
    expect(find.text('Check your phone'), findsOneWidget);
    expect(find.text('Code is required'), findsOneWidget);
    expect(find.byType(LiquidOtpInput), findsOneWidget);
  });

  testWidgets('LiquidOtpVerificationView switches text when verified', (WidgetTester tester) async {
    // 1. Build in initial state
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LiquidOtpVerificationView(
            length: 4,
            headingText: 'Enter Code',
            subtitleText: 'Check your phone',
            bodyText: 'Code is required',
            successBodyText: 'Code verified!',
            isSuccess: false,
          ),
        ),
      ),
    );

    expect(find.text('Code is required'), findsOneWidget);
    expect(find.text('Code verified!'), findsNothing);

    // 2. Re-pump with isSuccess = true
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LiquidOtpVerificationView(
            length: 4,
            headingText: 'Enter Code',
            subtitleText: 'Check your phone',
            bodyText: 'Code is required',
            successBodyText: 'Code verified!',
            isSuccess: true,
          ),
        ),
      ),
    );

    // Let the AnimatedSwitcher animation run
    await tester.pumpAndSettle();

    expect(find.text('Code is required'), findsNothing);
    expect(find.text('Code verified!'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_otp_input/premium_otp_input.dart';

void main() {
  group('OtpDigitsFormatter.normalize', () {
    test('keeps Latin digits', () {
      expect(OtpDigitsFormatter.normalize('0123456789'), '0123456789');
    });

    test('converts Arabic-Indic digits', () {
      expect(OtpDigitsFormatter.normalize('٠١٢٣٤٥٦٧٨٩'), '0123456789');
    });

    test('converts Extended Arabic-Indic digits', () {
      expect(OtpDigitsFormatter.normalize('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    });

    test('strips non-digits and mixes scripts', () {
      expect(OtpDigitsFormatter.normalize('١2-٣ a۴'), '1234');
    });
  });

  testWidgets('PremiumOtpInput accepts Arabic-Indic digits', (tester) async {
    final controller = TextEditingController();
    String? completed;
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PremiumOtpInput(
            length: 4,
            controller: controller,
            onCompleted: (code) => completed = code,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '١٢٣٤');
    await tester.pump();

    expect(controller.text, '1234');
    expect(completed, '1234');
  });

  testWidgets('BlobOtpInput accepts Arabic-Indic digits', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlobOtpInput(length: 4, controller: controller),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '٩٨٧٦');
    await tester.pump();

    expect(controller.text, '9876');
  });
}

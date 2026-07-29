import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:premium_otp_input/premium_otp_input.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget buildHarness({
    required TextEditingController controller,
    required bool Function() isVerifying,
    required bool Function() isSuccess,
    required bool Function() isError,
    required void Function(StateSetter) onSetState,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: StatefulBuilder(
              builder: (context, setState) {
                onSetState(setState);
                return LightningOtpVerificationView(
                  controller: controller,
                  isVerifying: isVerifying(),
                  isSuccess: isSuccess(),
                  isError: isError(),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('LightningOtpInput renders one box and one bridge per gap',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(24),
            child: LightningOtpInput(length: 4),
          ),
        ),
      ),
    );

    expect(find.byType(LightningOtpInput), findsOneWidget);
    expect(find.byKey(const ValueKey('lightning_box_0')), findsOneWidget);
    expect(find.byKey(const ValueKey('lightning_box_3')), findsOneWidget);
    expect(find.byType(LightningOtpBox), findsNWidgets(4));
    // One bridge sits in each of the three gaps.
    expect(find.byType(LightningOtpLink), findsNWidgets(3));
  });

  testWidgets('LightningOtpInput charges a box per entered digit',
      (tester) async {
    String? completed;
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: LightningOtpInput(
              length: 4,
              controller: controller,
              onCompleted: (value) => completed = value,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(LightningOtpInput));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '45');
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('4'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(completed, isNull);

    await tester.enterText(find.byType(TextField), '4565');
    await tester.pump(const Duration(milliseconds: 600));
    expect(completed, '4565');
  });

  testWidgets('LightningOtpVerificationView shows the flow label while verifying',
      (tester) async {
    final controller = TextEditingController(text: '4565');
    addTearDown(controller.dispose);

    bool isVerifying = false;
    late StateSetter setOuterState;

    await tester.pumpWidget(buildHarness(
      controller: controller,
      isVerifying: () => isVerifying,
      isSuccess: () => false,
      isError: () => false,
      onSetState: (s) => setOuterState = s,
    ));

    expect(find.text('Verify Identity'), findsOneWidget);
    expect(find.text('resend'), findsOneWidget);

    setOuterState(() => isVerifying = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Electric flow active'), findsOneWidget);
    // The row stays in place while verifying; only the spark runs.
    expect(find.byKey(const ValueKey('lightning_box_0')), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('LightningOtpVerificationView merges the boxes into the verified box',
      (tester) async {
    final controller = TextEditingController(text: '4565');
    addTearDown(controller.dispose);

    bool isVerifying = false;
    bool isSuccess = false;
    late StateSetter setOuterState;

    await tester.pumpWidget(buildHarness(
      controller: controller,
      isVerifying: () => isVerifying,
      isSuccess: () => isSuccess,
      isError: () => false,
      onSetState: (s) => setOuterState = s,
    ));

    setOuterState(() => isVerifying = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Verified Successfully'), findsNothing);

    setOuterState(() {
      isVerifying = false;
      isSuccess = true;
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The row has been replaced by the merging formation.
    expect(find.byKey(const ValueKey('lightning_box_0')), findsNothing);
    expect(find.text('Verified Successfully'), findsNothing);

    // Let the finale (1300ms) finish. The verified box keeps pulsing forever,
    // so pump fixed durations instead of pumpAndSettle.
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Verified Successfully'), findsOneWidget);
    expect(find.text('Your phone number has been verified'), findsOneWidget);
    expect(find.text('Verified and secure'), findsOneWidget);
    expect(find.text('resend'), findsNothing);
  });

  testWidgets('LightningOtpVerificationView returns to input after an error',
      (tester) async {
    final controller = TextEditingController(text: '1111');
    addTearDown(controller.dispose);

    bool isError = false;
    late StateSetter setOuterState;

    await tester.pumpWidget(buildHarness(
      controller: controller,
      isVerifying: () => false,
      isSuccess: () => false,
      isError: () => isError,
      onSetState: (s) => setOuterState = s,
    ));

    setOuterState(() => isError = true);
    await tester.pump();
    // Shake runs for 450ms and the boxes stay editable throughout.
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('lightning_box_0')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));

    setOuterState(() => isError = false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('resend'), findsOneWidget);
  });
}

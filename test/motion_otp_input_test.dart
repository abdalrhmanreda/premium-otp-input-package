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
                return MotionOtpVerificationView(
                  controller: controller,
                  isVerifying: isVerifying(),
                  isSuccess: isSuccess(),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('MotionOtpInput renders one box per digit', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(24),
            child: MotionOtpInput(length: 4),
          ),
        ),
      ),
    );

    expect(find.byType(MotionOtpInput), findsOneWidget);
    expect(find.byKey(const ValueKey('motion_box_0')), findsOneWidget);
    expect(find.byKey(const ValueKey('motion_box_3')), findsOneWidget);
  });

  testWidgets('MotionOtpInput orbits while verifying and returns to the row on failure',
      (tester) async {
    final controller = TextEditingController(text: '1234');
    addTearDown(controller.dispose);

    bool isVerifying = false;
    late StateSetter setOuterState;

    await tester.pumpWidget(buildHarness(
      controller: controller,
      isVerifying: () => isVerifying,
      isSuccess: () => false,
      onSetState: (s) => setOuterState = s,
    ));

    expect(find.byKey(const ValueKey('motion_box_0')), findsOneWidget);

    setOuterState(() => isVerifying = true);
    await tester.pump();
    // Deep into the loading loop: the row is replaced by the orbiting
    // formation and the digits are still visible.
    await tester.pump(const Duration(milliseconds: 2000));
    expect(find.byKey(const ValueKey('motion_box_0')), findsNothing);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Verified & Secured'), findsNothing);

    // Verification fails: the boxes fly back into the row.
    setOuterState(() => isVerifying = false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const ValueKey('motion_box_0')), findsOneWidget);
  });

  testWidgets('MotionOtpVerificationView collapses the orbit into the verified state',
      (tester) async {
    final controller = TextEditingController(text: '1234');
    addTearDown(controller.dispose);

    bool isVerifying = false;
    bool isSuccess = false;
    late StateSetter setOuterState;

    await tester.pumpWidget(buildHarness(
      controller: controller,
      isVerifying: () => isVerifying,
      isSuccess: () => isSuccess,
      onSetState: (s) => setOuterState = s,
    ));

    expect(find.text('Resend'), findsOneWidget);

    // Loading: boxes orbit.
    setOuterState(() => isVerifying = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('Verified & Secured'), findsNothing);

    // Success: the orbit collapses into the center box + ring.
    setOuterState(() {
      isVerifying = false;
      isSuccess = true;
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Verified & Secured'), findsNothing);

    // Let the finale (1100ms) finish; the ring keeps pulsing forever,
    // so pump fixed durations instead of pumpAndSettle.
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Verified & Secured'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text('Resend'), findsNothing);
  });

  testWidgets('MotionOtpVerificationView plays intro + finale when success arrives directly',
      (tester) async {
    final controller = TextEditingController(text: '1234');
    addTearDown(controller.dispose);

    bool isSuccess = false;
    late StateSetter setOuterState;

    await tester.pumpWidget(buildHarness(
      controller: controller,
      isVerifying: () => false,
      isSuccess: () => isSuccess,
      onSetState: (s) => setOuterState = s,
    ));

    setOuterState(() => isSuccess = true);
    await tester.pump();

    // Mid-choreography (intro 800ms + finale 1100ms): no label yet.
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('Verified & Secured'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Verified & Secured'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });
}

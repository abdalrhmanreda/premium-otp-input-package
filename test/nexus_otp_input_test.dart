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
        backgroundColor: Colors.black,
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: StatefulBuilder(
              builder: (context, setState) {
                onSetState(setState);
                return NexusOtpVerificationView(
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

  testWidgets('NexusOtpInput renders one node per digit', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(24),
            child: NexusOtpInput(length: 4),
          ),
        ),
      ),
    );

    expect(find.byType(NexusOtpInput), findsOneWidget);
    expect(find.byType(NexusOtpBox), findsNWidgets(4));
    expect(find.byKey(const ValueKey('nexus_box_0')), findsOneWidget);
    expect(find.byKey(const ValueKey('nexus_box_3')), findsOneWidget);
  });

  testWidgets('NexusOtpInput reports typed and injected values', (tester) async {
    final changes = <String>[];
    String? completed;
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: NexusOtpInput(
              length: 4,
              controller: controller,
              onChanged: changes.add,
              onCompleted: (value) => completed = value,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(NexusOtpInput));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '45');
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('4'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(changes.last, '45');
    expect(completed, isNull);

    // An SMS autofill writes straight into the controller; it must behave
    // exactly like typing.
    controller.text = '4545';
    await tester.pump(const Duration(milliseconds: 400));
    expect(completed, '4545');
  });

  testWidgets('NexusOtpVerificationView keeps the row while verifying',
      (tester) async {
    final controller = TextEditingController(text: '4545');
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

    expect(find.text("Let's verify your number"), findsOneWidget);
    expect(find.text('Resend'), findsOneWidget);

    setOuterState(() => isVerifying = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Verifying your code'), findsOneWidget);
    expect(find.byType(NexusOtpBox), findsNWidgets(4));
  });

  testWidgets('NexusOtpVerificationView collapses the lattice into the check',
      (tester) async {
    final controller = TextEditingController(text: '4545');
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
    await tester.pump(const Duration(milliseconds: 600));

    setOuterState(() {
      isVerifying = false;
      isSuccess = true;
    });
    await tester.pump();

    // Mid-lattice: the nodes are still on stage, the copy has not switched.
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byType(NexusOtpBox), findsNWidgets(4));
    expect(find.text('Verified Successfully'), findsNothing);

    // Past the collapse the nodes are gone.
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byType(NexusOtpBox), findsNothing);

    // Let the finale (2800ms) finish. The verified node keeps breathing, so
    // pump fixed durations instead of pumpAndSettle.
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Verified Successfully'), findsOneWidget);
    expect(find.text('Your number has been verified.'), findsOneWidget);
    expect(find.text('Verified and Secure'), findsOneWidget);
    expect(find.text('Resend'), findsNothing);
  });

  testWidgets('NexusOtpVerificationView stays editable through an error',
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
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(NexusOtpBox), findsNWidgets(4));

    await tester.pump(const Duration(milliseconds: 400));
    setOuterState(() => isError = false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Resend'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_otp_input/premium_otp_input.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  /// The blob chains its stages on awaited controllers, so the sequence only
  /// advances if it gets real frames — a single long [WidgetTester.pump] would
  /// stall it between stages.
  Future<void> pumpFrames(WidgetTester tester, Duration total) async {
    const step = Duration(milliseconds: 16);
    for (var t = Duration.zero; t < total; t += step) {
      await tester.pump(step);
    }
  }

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
                return BlobOtpVerificationView(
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

  testWidgets('BlobOtpInput renders one slot per digit', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(24),
            child: BlobOtpInput(length: 4),
          ),
        ),
      ),
    );

    expect(find.byType(BlobOtpInput), findsOneWidget);
    expect(find.byType(BlobOtpSlot), findsNWidgets(4));
  });

  testWidgets('BlobOtpInput reports typed and injected values', (tester) async {
    final changes = <String>[];
    String? completed;
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: BlobOtpInput(
              length: 4,
              controller: controller,
              onChanged: changes.add,
              onCompleted: (value) => completed = value,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(BlobOtpInput));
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

  testWidgets('BlobOtpInput eats one slot per hop', (tester) async {
    final controller = TextEditingController(text: '4545');
    addTearDown(controller.dispose);

    bool isVerifying = false;
    late StateSetter setOuterState;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: StatefulBuilder(
              builder: (context, setState) {
                setOuterState = setState;
                return BlobOtpInput(
                  length: 4,
                  controller: controller,
                  showLoadingAnimation: isVerifying,
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('4'), findsNWidgets(2));

    setOuterState(() => isVerifying = true);
    await tester.pump();

    // Spawn (300ms) plus the first two hops of the journey (460ms each).
    await pumpFrames(tester, const Duration(milliseconds: 1300));
    final opacities = tester
        .widgetList<Opacity>(
          find.descendant(
            of: find.byType(BlobOtpSlot),
            matching: find.byType(Opacity),
          ),
        )
        .map((o) => o.opacity)
        .toList();

    // Slots are eaten left to right, so opacity must be non-decreasing.
    expect(opacities.length, 4);
    expect(opacities.first, lessThan(opacities.last));
    for (var i = 1; i < opacities.length; i++) {
      expect(opacities[i], greaterThanOrEqualTo(opacities[i - 1]));
    }

    // Past the whole journey every digit is gone.
    await pumpFrames(tester, const Duration(milliseconds: 1000));
    final settled = tester
        .widgetList<Opacity>(
          find.descendant(
            of: find.byType(BlobOtpSlot),
            matching: find.byType(Opacity),
          ),
        )
        .map((o) => o.opacity);
    expect(settled.every((o) => o == 0), isTrue);

    // The blob keeps breathing, so stop the pending timers explicitly.
    setOuterState(() => isVerifying = false);
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('BlobOtpVerificationView keeps the row while verifying',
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
    expect(find.text('Resend'), findsNothing); // still counting down

    setOuterState(() => isVerifying = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Verifying your code'), findsOneWidget);
    expect(find.byType(BlobOtpSlot), findsNWidgets(4));

    setOuterState(() => isVerifying = false);
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('BlobOtpVerificationView lands on the verified badge',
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

    // The copy only switches once the tick lands, not the moment success is set.
    await pumpFrames(tester, const Duration(milliseconds: 300));
    expect(find.text('Verified Successfully'), findsNothing);

    // Journey (~2.1s) plus the finale up to the tick (~930ms in).
    await pumpFrames(tester, const Duration(milliseconds: 3200));

    expect(find.text('Verified Successfully'), findsOneWidget);
    expect(find.text('Your number has been verified.'), findsOneWidget);
    expect(find.text('Verified and Secure'), findsOneWidget);
    expect(find.text('Resend'), findsNothing);
  });

  testWidgets('BlobOtpVerificationView stays editable through an error',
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
    expect(find.byType(BlobOtpSlot), findsNWidgets(4));

    await tester.pump(const Duration(milliseconds: 400));
    setOuterState(() => isError = false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('1'), findsNWidgets(4));
  });
}

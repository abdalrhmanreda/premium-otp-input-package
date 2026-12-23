import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_otp_input/premium_otp_input.dart';

void main() {
  /// The sequence is chained on awaited controllers, so it only advances if it
  /// gets real frames.
  Future<void> pumpFrames(WidgetTester tester, int milliseconds) async {
    for (var t = 0; t < milliseconds; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  for (final style in SlingshotStyle.values) {
    group('Slingshot ${style.name}', () {
      late TextEditingController controller;
      late List<bool> verdicts;
      late List<String> completed;
      late int finales;
      var verifying = false;
      var success = false;
      var error = false;
      late StateSetter update;

      setUp(() {
        controller = TextEditingController();
        verdicts = [];
        completed = [];
        finales = 0;
        verifying = success = error = false;
      });
      tearDown(() => controller.dispose());

      Future<void> pumpInput(WidgetTester tester) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) {
                  update = setState;
                  return SlingshotOtpInput(
                    style: style,
                    controller: controller,
                    showLoadingAnimation: verifying,
                    showSuccessAnimation: success,
                    isError: error,
                    // Rebuilding the parent from here must be safe.
                    onVerdict: (matched) =>
                        setState(() => verdicts.add(matched)),
                    onCompleted: completed.add,
                    onSuccessAnimationCompleted: () => finales++,
                  );
                },
              ),
            ),
          ),
        ),
      );

      testWidgets('fills one slot per digit and settles', (tester) async {
        await pumpInput(tester);
        expect(find.byType(SlingshotOtpSlot), findsNWidgets(6));

        await tester.tap(find.byType(SlingshotOtpInput));
        await tester.pump();
        await tester.enterText(find.byType(TextField), '27');
        await tester.pumpAndSettle();
        expect(find.text('2'), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
        expect(completed, isEmpty);

        // A pasted code behaves like typing.
        controller.text = '274853';
        await tester.pumpAndSettle();
        expect(completed, ['274853']);

        controller.text = '2748';
        await tester.pumpAndSettle();
        expect(find.text('3'), findsNothing);
      });

      testWidgets('holds an early verdict until the payload lands', (
        tester,
      ) async {
        await pumpInput(tester);
        controller.text = '274853';
        update(() => verifying = true);
        await pumpFrames(tester, 200);
        update(() {
          verifying = false;
          success = true;
        });
        await pumpFrames(tester, 200);
        expect(verdicts, isEmpty);

        await pumpFrames(tester, 3500);
        expect(verdicts, [true]);
        expect(finales, 1);
        expect(find.text('Verified'), findsOneWidget);
      });

      testWidgets('waits for a slow check, then rejects and keeps the text', (
        tester,
      ) async {
        await pumpInput(tester);
        controller.text = '274853';
        update(() => verifying = true);
        await pumpFrames(tester, 6000);
        expect(verdicts, isEmpty);

        update(() {
          verifying = false;
          error = true;
        });
        await pumpFrames(tester, 200);
        expect(verdicts, [false]);

        await tester.pumpAndSettle();
        expect(controller.text, '274853');
        expect(find.text('8'), findsOneWidget);
        expect(finales, 0);

        // And a second attempt runs from the top.
        update(() => error = false);
        controller.text = '';
        controller.text = '111111';
        update(() => verifying = true);
        await pumpFrames(tester, 2500);
        update(() {
          verifying = false;
          success = true;
        });
        await tester.pumpAndSettle();
        expect(verdicts, [false, true]);
        expect(finales, 1);
      });

      testWidgets('accepts typing while a code is being thrown out', (
        tester,
      ) async {
        await pumpInput(tester);
        controller.text = '274853';
        update(() => error = true);
        await pumpFrames(tester, 2000);
        expect(verdicts, [false]);

        update(() => error = false);
        controller.text = '';
        await tester.pump();
        controller.text = '9';
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(SlingshotOtpSlot, '9'),
          findsOneWidget,
        );
      });

      testWidgets('survives being withdrawn at any point', (tester) async {
        for (final after in [50, 900, 1300, 1450, 2500]) {
          await pumpInput(tester);
          controller.text = '274853';
          update(() => verifying = true);
          await pumpFrames(tester, after);
          update(() => verifying = false);
          controller.clear();
          await tester.pumpAndSettle();
          expect(verdicts, isEmpty);
        }

        // Disposal mid-sequence must not touch dead controllers.
        controller.text = '274853';
        update(() => verifying = true);
        await pumpFrames(tester, 1200);
        await tester.pumpWidget(const SizedBox());
        await pumpFrames(tester, 1000);
        expect(tester.takeException(), isNull);
      });

      testWidgets('starts verified without replaying the finale', (
        tester,
      ) async {
        success = true;
        await pumpInput(tester);
        await tester.pump();
        expect(verdicts, [true]);
        expect(finales, 1);
        expect(tester.binding.hasScheduledFrame, isFalse);
      });
    });
  }

  group('SlingshotOtpVerificationView', () {
    Future<void> pumpView(
      WidgetTester tester, {
      TextEditingController? controller,
      bool isError = false,
      bool isSuccess = false,
      bool isVerifying = false,
      double width = 360,
      TextDirection direction = TextDirection.ltr,
      double textScale = 1,
    }) => tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Directionality(
            textDirection: direction,
            child: Scaffold(
              body: SingleChildScrollView(
                child: Center(
                  child: SizedBox(
                    width: width,
                    child: SlingshotOtpVerificationView(
                      style: SlingshotStyle.avatar,
                      profile: const SlingshotProfile(
                        name: 'Sam Rivers',
                        handle: '@samrivers',
                      ),
                      controller: controller,
                      isError: isError,
                      isSuccess: isSuccess,
                      isVerifying: isVerifying,
                      errorSubtitle: '2 tries left',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    testWidgets('changes the header only once the payload lands', (
      tester,
    ) async {
      final controller = TextEditingController(text: '274853');
      addTearDown(controller.dispose);
      await pumpView(tester, controller: controller);
      await pumpView(tester, controller: controller, isError: true);
      await pumpFrames(tester, 200);
      expect(find.text('2 tries left'), findsNothing);

      await pumpFrames(tester, 1500);
      expect(find.text('Not a match'), findsOneWidget);
      expect(find.text('2 tries left'), findsOneWidget);

      await pumpView(tester, controller: controller);
      await pumpFrames(tester, 1500);
      expect(find.text('Enter the code'), findsOneWidget);

      await pumpView(tester, controller: controller, isSuccess: true);
      await pumpFrames(tester, 3500);
      expect(find.text('Sam Rivers'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
    });

    testWidgets('pastes the code out of a whole message', (tester) async {
      var clipboard = 'Order 12: your code is 482916. Expires in 10 min.';
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => call.method == 'Clipboard.getData'
            ? <String, Object?>{'text': clipboard}
            : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpView(tester, controller: controller);

      Future<String> paste(String text) async {
        clipboard = text;
        controller.clear();
        await tester.tap(find.text('Paste code'));
        await pumpFrames(tester, 1200);
        return controller.text;
      }

      expect(await paste(clipboard), '482916');
      expect(await paste('482 916'), '482916');
      expect(await paste('٤٨٢٩١٦'), '482916');
      expect(await paste('+1 555 010 0142'), isEmpty);
    });

    testWidgets('fits narrow, right-to-left and large-text layouts', (
      tester,
    ) async {
      await pumpView(tester, width: 260);
      await pumpFrames(tester, 100);
      await pumpView(tester, direction: TextDirection.rtl, textScale: 2);
      await pumpFrames(tester, 100);
      expect(tester.takeException(), isNull);
    });
  });
}

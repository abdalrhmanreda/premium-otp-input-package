import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_otp_input/premium_otp_input.dart';

typedef _Build =
    Widget Function(
      TextEditingController controller,
      FocusNode focusNode,
      bool isVerifying,
      ValueChanged<String> onCompleted,
    );

/// Every style that owns a text field, so none can drift from the others.
final Map<String, _Build> _styles = {
  'standard': (c, f, v, done) => PremiumOtpInput(
    length: 4,
    controller: c,
    focusNode: f,
    isVerifying: v,
    onCompleted: done,
  ),
  'custom': (c, f, v, done) => CustomOtpVerificationView(
    length: 4,
    controller: c,
    focusNode: f,
    isVerifying: v,
    onCompleted: done,
  ),
  'liquid': (c, f, v, done) => LiquidOtpInput(
    length: 4,
    controller: c,
    focusNode: f,
    isVerifying: v,
    onCompleted: done,
  ),
  'motion': (c, f, v, done) => MotionOtpInput(
    length: 4,
    controller: c,
    focusNode: f,
    showLoadingAnimation: v,
    onCompleted: done,
  ),
  'lightning': (c, f, v, done) => LightningOtpInput(
    length: 4,
    controller: c,
    focusNode: f,
    showLoadingAnimation: v,
    onCompleted: done,
  ),
  'sigil': (c, f, v, done) => SigilOtpInput(
    length: 4,
    controller: c,
    focusNode: f,
    showLoadingAnimation: v,
    onCompleted: done,
  ),
  'nexus': (c, f, v, done) => NexusOtpInput(
    length: 4,
    controller: c,
    focusNode: f,
    showLoadingAnimation: v,
    onCompleted: done,
  ),
  'blob': (c, f, v, done) => BlobOtpInput(
    length: 4,
    controller: c,
    focusNode: f,
    showLoadingAnimation: v,
    onCompleted: done,
  ),
  'slingshot': (c, f, v, done) => SlingshotOtpInput(
    length: 4,
    controller: c,
    focusNode: f,
    showLoadingAnimation: v,
    onCompleted: done,
  ),
};

void main() {
  Future<void> pumpFrames(WidgetTester tester, int milliseconds) async {
    for (var t = 0; t < milliseconds; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Widget host(Widget child) => MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(child: SizedBox(width: 700, child: child)),
    ),
  );

  /// Leaves the app, lets [whileAway] run, and comes back.
  Future<void> roundTrip(WidgetTester tester, VoidCallback whileAway) async {
    Future<void> go(List<AppLifecycleState> states) async {
      for (final state in states) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pump();
      }
    }

    await go(const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    whileAway();
    await go(const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await tester.pump();
  }

  for (final MapEntry(key: name, value: build) in _styles.entries) {
    testWidgets('$name keeps the code out of the keyboard dictionary', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      await tester.pumpWidget(
        host(build(controller, focusNode, false, (_) {})),
      );
      focusNode.requestFocus();
      await tester.pump();

      final config = tester.testTextInput.setClientArgs!;
      expect(config['enableSuggestions'], isFalse);
      expect(config['autocorrect'], isFalse);
      expect(config['enableIMEPersonalizedLearning'], isFalse);
    });

    testWidgets('$name takes no second code while the first is checked', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      final completed = <String>[];
      var isVerifying = false;
      late StateSetter update;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return build(controller, focusNode, isVerifying, completed.add);
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), '1111');
      await tester.pump();
      expect(completed, ['1111']);

      update(() => isVerifying = true);
      await pumpFrames(tester, 200);

      // The keyboard is gone and a tap does not bring it back.
      expect(tester.testTextInput.hasAnyClients, isFalse);
      await tester.tapAt(const Offset(200, 20));
      await pumpFrames(tester, 100);
      expect(tester.testTextInput.hasAnyClients, isFalse);

      // Autofill plugins write straight into the controller.
      controller.text = '111';
      controller.text = '2222';
      await tester.pump();
      expect(completed, ['1111']);

      // Once the check is over the next code goes through as usual.
      update(() => isVerifying = false);
      controller.clear();
      await pumpFrames(tester, 1500);
      await tester.enterText(find.byType(TextField), '3333');
      await tester.pump();
      expect(completed, ['1111', '3333']);

      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('PIN mode asks the platform for a secure field', (tester) async {
    for (final obscure in [true, false]) {
      await tester.pumpWidget(
        host(PremiumOtpInput(length: 4, obscureText: obscure)),
      );
      await tester.showKeyboard(find.byType(TextField));
      await tester.pump();
      expect(tester.testTextInput.setClientArgs!['obscureText'], obscure);
    }
  });

  group('after a trip to the background', () {
    late TextEditingController controller;
    setUp(() => controller = TextEditingController());
    tearDown(() => controller.dispose());

    Future<String> wipedWhileAway(WidgetTester tester, Widget input) async {
      await tester.pumpWidget(host(input));
      controller.text = '12';
      await tester.pump();
      await roundTrip(tester, controller.clear);
      return controller.text;
    }

    testWidgets('a wiped PIN stays wiped', (tester) async {
      expect(
        await wipedWhileAway(
          tester,
          PremiumOtpInput(controller: controller, obscureText: true),
        ),
        isEmpty,
      );
    });

    testWidgets('PIN mode can still opt in to restoring', (tester) async {
      expect(
        await wipedWhileAway(
          tester,
          PremiumOtpInput(
            controller: controller,
            obscureText: true,
            restoreOnResume: true,
          ),
        ),
        '12',
      );
    });

    final views = <String, Widget Function(bool restore)>{
      'standard': (r) =>
          PremiumOtpInput(controller: controller, restoreOnResume: r),
      'custom': (r) =>
          CustomOtpVerificationView(controller: controller, restoreOnResume: r),
      'liquid': (r) =>
          LiquidOtpVerificationView(controller: controller, restoreOnResume: r),
      'motion': (r) =>
          MotionOtpVerificationView(controller: controller, restoreOnResume: r),
      'lightning': (r) => LightningOtpVerificationView(
        controller: controller,
        restoreOnResume: r,
      ),
      'sigil': (r) =>
          SigilOtpVerificationView(controller: controller, restoreOnResume: r),
      'nexus': (r) =>
          NexusOtpVerificationView(controller: controller, restoreOnResume: r),
      'blob': (r) =>
          BlobOtpVerificationView(controller: controller, restoreOnResume: r),
      'slingshot': (r) => SlingshotOtpVerificationView(
        controller: controller,
        restoreOnResume: r,
      ),
    };
    for (final MapEntry(key: name, value: view) in views.entries) {
      testWidgets('$name restores only when allowed to', (tester) async {
        tester.view.physicalSize = const Size(1000, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        // Keyed so the second pass starts from a fresh state.
        expect(
          await wipedWhileAway(
            tester,
            KeyedSubtree(key: const ValueKey(false), child: view(false)),
          ),
          isEmpty,
        );
        expect(
          await wipedWhileAway(
            tester,
            KeyedSubtree(key: const ValueKey(true), child: view(true)),
          ),
          '12',
        );
      });
    }
  });
}

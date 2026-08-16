import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:premium_otp_input/premium_otp_input.dart';

/// Drives the binding out of the foreground.
///
/// The lifecycle manager rejects skipped states, so every step has to be walked
/// rather than jumping straight to `paused`. The OS also drops the keyboard on
/// the way out, which [TestTextInput.hide] stands in for.
Future<void> background(WidgetTester tester) async {
  for (final state in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
    await tester.pump();
  }
  tester.testTextInput.hide();
}

/// Brings the app back, passing through `hidden` and `inactive` again.
Future<void> foreground(WidgetTester tester) async {
  for (final state in const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
    await tester.pump();
  }
  await tester.pump();
}

void main() {
  Future<TextEditingController> pumpInput(WidgetTester tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PremiumOtpInput(length: 4, controller: controller),
        ),
      ),
    );
    return controller;
  }

  testWidgets('digits survive the app being backgrounded and resumed',
      (tester) async {
    final controller = await pumpInput(tester);

    await tester.tap(find.byType(PremiumOtpInput));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '12');

    await background(tester);

    // Android autofill can push an empty value into a oneTimeCode field while
    // the app is away. Stand in for that wipe.
    controller.clear();

    await foreground(tester);

    expect(controller.text, '12');
    expect(controller.selection.baseOffset, 2);
  });

  testWidgets('a value that survived the round trip is left alone',
      (tester) async {
    final controller = await pumpInput(tester);

    await tester.tap(find.byType(PremiumOtpInput));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '12');

    await background(tester);
    await foreground(tester);

    expect(controller.text, '12');

    // And the restore must not fight the user once they are back.
    await tester.enterText(find.byType(TextField), '1234');
    await tester.pump();
    expect(controller.text, '1234');
  });

  testWidgets('the keyboard comes back on resume', (tester) async {
    await pumpInput(tester);

    await tester.tap(find.byType(PremiumOtpInput));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await background(tester);
    expect(tester.testTextInput.isVisible, isFalse);

    await foreground(tester);

    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('tapping a box after a resume reopens the keyboard',
      (tester) async {
    await pumpInput(tester);

    await tester.tap(find.byType(PremiumOtpInput));
    await tester.pump();

    await background(tester);
    await foreground(tester);

    // Focus was never released, so the old
    // `if (!focusNode.hasFocus) requestFocus()` guard swallowed this tap and
    // the keyboard stayed gone for good.
    tester.testTextInput.hide();
    await tester.tap(find.byType(PremiumOtpInput));
    await tester.pump();
    await tester.pump();

    expect(tester.testTextInput.isVisible, isTrue);
  });
}

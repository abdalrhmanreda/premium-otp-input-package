import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Keeps the hidden OTP [TextField] usable across a trip out of the app — the
/// round trip to a messaging app to read the code is part of every OTP flow, so
/// it has to survive it.
///
/// Two things break on that round trip:
///
/// * The platform tears down the text-input connection and dismisses the
///   keyboard, but the framework-side [FocusNode] keeps reporting
///   `hasFocus == true`. A tap handler written as
///   `if (!focusNode.hasFocus) focusNode.requestFocus()` is then a permanent
///   no-op and the keyboard can never be brought back.
/// * Android autofill can push an empty value into a field carrying
///   [AutofillHints.oneTimeCode] while the app is away, wiping digits that were
///   already typed.
///
/// The keeper snapshots the value on the way out, puts it back on the way in,
/// and rebuilds the input connection so the keyboard reopens on tap.
class OtpFocusKeeper with WidgetsBindingObserver {
  OtpFocusKeeper({
    required this.focusNode,
    required this.controller,
    required this.restoreOnResume,
  });

  final FocusNode focusNode;
  final TextEditingController controller;

  /// Whether a value wiped in the background may be put back.
  ///
  /// Nothing tells autofill's wipe from an app clearing a PIN on purpose, so
  /// the owner decides. Read each time, so a rebuild can change the answer.
  final bool Function() restoreOnResume;

  /// Value captured the last time the app left the foreground.
  String? _savedValue;

  /// True between leaving the foreground and coming back.
  ///
  /// The trip out and the trip back in both pass through `inactive` and
  /// `hidden`, so without this the snapshot would be retaken on the way in —
  /// after the wipe — and there would be nothing left to restore.
  bool _away = false;

  /// Set while the platform input connection is presumed dead, so the next
  /// [openKeyboard] rebuilds it instead of shouting at a closed channel.
  bool _needsReconnect = false;

  /// Set by [detach] so post-frame callbacks scheduled just before disposal
  /// don't reach a disposed [FocusNode] or [TextEditingController].
  bool _detached = false;

  void attach() => WidgetsBinding.instance.addObserver(this);

  void detach() {
    _detached = true;
    WidgetsBinding.instance.removeObserver(this);
  }

  /// Focuses the hidden field and asks the platform for the keyboard.
  ///
  /// Call this unconditionally from the tap handler. Guarding on
  /// `!focusNode.hasFocus` is what breaks after a background round trip: focus
  /// is still held, so the guard swallows the tap.
  void openKeyboard() {
    if (!focusNode.hasFocus) {
      _needsReconnect = false;
      focusNode.requestFocus();
      return;
    }

    if (_needsReconnect) {
      // Focus was never released — only the connection died. Bounce the node so
      // EditableText attaches a fresh one, then ask for the keyboard.
      _needsReconnect = false;
      focusNode.unfocus();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_detached) return;
        focusNode.requestFocus();
        _showKeyboard();
      });
      return;
    }

    _showKeyboard();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        if (!_away) {
          _away = true;
          _savedValue = restoreOnResume() ? controller.text : null;
        }
        // `inactive` alone is a transient overlay — a notification banner or the
        // control centre — and leaves the input connection intact. Only the
        // states that really background the app warrant a reconnect.
        if (state != AppLifecycleState.inactive) _needsReconnect = true;
      case AppLifecycleState.resumed:
        if (!_away) return;
        _away = false;
        _onResumed();
      case AppLifecycleState.detached:
        break;
    }
  }

  void _onResumed() {
    _restoreValue();

    // Autofill can clear the field a frame or two after the resume event, so
    // check once more before dropping the snapshot.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_detached) return;
      _restoreValue();
      _savedValue = null;
    });

    if (focusNode.hasFocus) {
      // The user was mid-entry when they left. Give the keyboard back rather
      // than making them tap a box that would not respond anyway.
      openKeyboard();
    }
  }

  /// Puts back digits that were wiped while the app was in the background.
  ///
  /// Only fires when the field came back empty, so a value that survived — or
  /// one the user cleared themselves after resuming — is never clobbered.
  void _restoreValue() {
    final saved = _savedValue;
    if (saved == null || saved.isEmpty || controller.text.isNotEmpty) return;
    controller.value = TextEditingValue(
      text: saved,
      selection: TextSelection.collapsed(offset: saved.length),
    );
  }

  void _showKeyboard() =>
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
}

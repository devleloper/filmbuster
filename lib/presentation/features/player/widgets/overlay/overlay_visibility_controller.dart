import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../theme/app_durations.dart';

/// Why the controls stay on screen for now.
enum OverlayHold { paused, seeking, menu, screenReader }

/// Whether the player controls are on screen. They hide on their own
/// [idleTimeout] after the last [show], unless something holds them.
class OverlayVisibilityController extends ChangeNotifier {
  OverlayVisibilityController() {
    _restartTimer();
  }

  static const idleTimeout = AppDurations.playerIdle;

  final Set<OverlayHold> _holds = {};
  bool _visible = true;
  Timer? _timer;

  bool get visible => _visible;

  void setHeld(OverlayHold reason, {required bool held}) {
    final changed = held ? _holds.add(reason) : _holds.remove(reason);
    if (!changed) return;
    if (held && reason == OverlayHold.screenReader) _setVisible(true);
    _restartTimer();
  }

  void show() {
    _setVisible(true);
    _restartTimer();
  }

  /// Hides the controls at once. For screen reader users they stay: once
  /// gone, they would leave nothing to focus.
  void hide() {
    if (_holds.contains(OverlayHold.screenReader)) return;
    _timer?.cancel();
    _setVisible(false);
  }

  void _setVisible(bool value) {
    if (_visible == value) return;
    _visible = value;
    notifyListeners();
  }

  void _restartTimer() {
    _timer?.cancel();
    if (_visible && _holds.isEmpty) _timer = Timer(idleTimeout, hide);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

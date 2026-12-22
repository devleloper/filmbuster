import 'package:flutter/services.dart';

/// The orientations a phone may turn the player to. Fullscreen keeps it on
/// its side, whichever way the phone is held.
List<DeviceOrientation> playerOrientations({required bool fullscreen}) =>
    fullscreen
    ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
    : DeviceOrientation.values;

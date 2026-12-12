import 'dart:async';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:filmbuster/presentation/features/player/vr/camera_background.dart';
import 'package:filmbuster/presentation/features/player/vr/services/vr_camera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler_platform_interface/permission_handler_platform_interface.dart';

/// A back camera that finishes starting when the test says so.
class _SlowCamera extends CameraPlatform {
  final _started = Completer<void>();

  /// Ids of the cameras released so far.
  final List<int> released = [];

  void finishStarting() => _started.complete();

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
    CameraDescription(
      name: 'back',
      lensDirection: CameraLensDirection.back,
      sensorOrientation: 90,
    ),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings mediaSettings,
  ) async => 1;

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) => _started.future;

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.fromFuture(
        _started.future.then(
          (_) => CameraInitializedEvent(
            cameraId,
            640,
            480,
            ExposureMode.auto,
            false,
            FocusMode.auto,
            false,
          ),
        ),
      );

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) =>
      StreamController<CameraErrorEvent>().stream;

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream.empty();

  @override
  Widget buildPreview(int cameraId) => Texture(textureId: cameraId);

  @override
  Future<void> dispose(int cameraId) async => released.add(cameraId);
}

class _CameraAllowed extends PermissionHandlerPlatform {
  @override
  Future<Map<Permission, PermissionStatus>> requestPermissions(
    List<Permission> permissions,
  ) async => {
    for (final permission in permissions) permission: PermissionStatus.granted,
  };
}

Widget _thumbnail(VrCamera camera) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: SizedBox.square(
      dimension: 120,
      child: CameraPreviewThumbnail(camera: camera),
    ),
  ),
);

void main() {
  late _SlowCamera device;

  setUp(() {
    device = _SlowCamera();
    CameraPlatform.instance = device;
    PermissionHandlerPlatform.instance = _CameraAllowed();
  });

  testWidgets('the thumbnail stops the preview when its camera closes', (
    tester,
  ) async {
    final camera = VrCamera();
    device.finishStarting();
    await tester.runAsync(camera.open);
    await tester.pumpWidget(_thumbnail(camera));
    await tester.pump();
    expect(find.byType(Texture), findsOneWidget);

    await tester.runAsync(camera.close);
    // The closing sheet still rebuilds its content.
    await tester.pumpWidget(_thumbnail(camera));

    expect(tester.takeException(), isNull);
    expect(find.byType(Texture), findsNothing);
    expect(device.released, [1]);
  });
}

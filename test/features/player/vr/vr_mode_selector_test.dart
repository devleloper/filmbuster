import 'package:camera/camera.dart';
import 'package:filmbuster/l10n/app_localizations.dart';
import 'package:filmbuster/presentation/features/player/vr/services/vr_camera.dart';
import 'package:filmbuster/presentation/features/player/vr/vr_mode_selection.dart';
import 'package:filmbuster/presentation/features/player/vr/vr_mode_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubCamera implements VrCamera {
  @override
  ValueListenable<CameraController?> get controller => ValueNotifier(null);

  @override
  Future<void> open() async {}

  @override
  Future<void> close() async {}
}

void main() {
  testWidgets(
    'redesigned VR modal selects black screen or spatial mode cleanly',
    (tester) async {
      VrModeSelection? result;
      final camera = _StubCamera();

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(900, 700)),
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await showVrModeSelector(context, camera);
                  },
                  child: const Text('Launch VR'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Launch VR'));
      await tester.pumpAndSettle();

      expect(find.text('VR cinema'), findsOneWidget);
      expect(find.text('Black screen'), findsOneWidget);
      expect(find.text('Spatial'), findsOneWidget);

      await tester.tap(find.text('Spatial'));
      await tester.pumpAndSettle();
      expect(find.text('Background dimming'), findsOneWidget);

      await tester.tap(find.text('Enter VR'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.mode, VrMode.spatial);
    },
  );
}

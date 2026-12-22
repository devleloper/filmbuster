import 'package:filmbuster/presentation/features/player/widgets/overlay/overlay_visibility_controller.dart';
import 'package:flutter_test/flutter_test.dart';

const _idle = OverlayVisibilityController.idleTimeout;
const _almostIdle = Duration(milliseconds: 2800);

void main() {
  // Runs on the clock of a widget test.
  void controllerTest(
    String description,
    Future<void> Function(
      WidgetTester tester,
      OverlayVisibilityController controller,
    )
    body,
  ) => testWidgets(description, (tester) async {
    final controller = OverlayVisibilityController();
    await body(tester, controller);
    controller.dispose();
  });

  controllerTest('the controls hide once idle', (tester, controller) async {
    await tester.pump(_almostIdle);
    expect(controller.visible, isTrue);

    await tester.pump(_idle - _almostIdle);
    expect(controller.visible, isFalse);
  });

  controllerTest('using the controls starts the idle time over', (
    tester,
    controller,
  ) async {
    await tester.pump(_almostIdle);
    controller.show();

    await tester.pump(_almostIdle);
    expect(controller.visible, isTrue);

    await tester.pump(_idle - _almostIdle);
    expect(controller.visible, isFalse);
  });

  for (final reason in OverlayHold.values) {
    controllerTest('a ${reason.name} hold keeps them up until it ends', (
      tester,
      controller,
    ) async {
      controller.setHeld(reason, held: true);
      await tester.pump(_idle * 3);
      expect(controller.visible, isTrue);

      controller.setHeld(reason, held: false);
      await tester.pump(_almostIdle);
      expect(controller.visible, isTrue);

      await tester.pump(_idle - _almostIdle);
      expect(controller.visible, isFalse);
    });
  }

  controllerTest('they stay up until the last hold ends', (
    tester,
    controller,
  ) async {
    controller
      ..setHeld(OverlayHold.paused, held: true)
      ..setHeld(OverlayHold.menu, held: true)
      ..setHeld(OverlayHold.menu, held: false);
    await tester.pump(_idle * 3);
    expect(controller.visible, isTrue);

    controller.setHeld(OverlayHold.paused, held: false);
    await tester.pump(_idle);
    expect(controller.visible, isFalse);
  });

  controllerTest('repeating a hold does not put off hiding once it ends', (
    tester,
    controller,
  ) async {
    controller
      ..setHeld(OverlayHold.paused, held: true)
      ..setHeld(OverlayHold.paused, held: true)
      ..setHeld(OverlayHold.paused, held: false);
    await tester.pump(_almostIdle);
    controller.setHeld(OverlayHold.paused, held: false);

    await tester.pump(_idle - _almostIdle);
    expect(controller.visible, isFalse);
  });

  controllerTest('a viewer can hide the controls of a paused film', (
    tester,
    controller,
  ) async {
    controller
      ..setHeld(OverlayHold.paused, held: true)
      ..hide();

    expect(controller.visible, isFalse);
  });

  controllerTest('a screen reader brings hidden controls back and keeps them', (
    tester,
    controller,
  ) async {
    controller
      ..hide()
      ..setHeld(OverlayHold.screenReader, held: true);
    expect(controller.visible, isTrue);

    controller.hide();
    expect(controller.visible, isTrue);
  });

  controllerTest('listeners hear only about changes', (
    tester,
    controller,
  ) async {
    final changes = <bool>[];
    controller.addListener(() => changes.add(controller.visible));

    controller
      ..show()
      ..hide()
      ..hide()
      ..show();

    expect(changes, [false, true]);
  });
}

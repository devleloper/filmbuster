import 'package:filmbuster/presentation/features/player/services/player_platform_native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _phonesAndTablets = TargetPlatformVariant({
  TargetPlatform.android,
  TargetPlatform.iOS,
});

void main() {
  for (final (window, name, enlarges) in const [
    (Size(390, 844), 'an upright phone', true),
    (Size(844, 390), 'a phone on its side', false),
    (Size(820, 1180), 'an upright tablet', false),
    (Size(1180, 820), 'a tablet on its side', false),
  ]) {
    testWidgets('fullscreen ${enlarges ? 'enlarges' : 'does not enlarge'} the '
        'video on $name', (tester) async {
      expect(fullscreenEnlarges(window), enlarges);
    }, variant: _phonesAndTablets);
  }

  testWidgets('fullscreen enlarges the video in a desktop window', (
    tester,
  ) async {
    expect(fullscreenEnlarges(const Size(1440, 900)), isTrue);
    expect(fullscreenEnlarges(const Size(640, 560)), isTrue);
  }, variant: TargetPlatformVariant.desktop());

  testWidgets('a macOS window reports its fullscreen, whoever changes it', (
    tester,
  ) async {
    const channel = EventChannel('dev.devlet.filmbuster/window_fullscreen');
    final messenger = tester.binding.defaultBinaryMessenger;
    late final MockStreamHandlerEventSink window;
    messenger.setMockStreamHandler(
      channel,
      MockStreamHandler.inline(
        onListen: (_, events) {
          window = events..success(false);
        },
      ),
    );
    final changes = <bool>[];
    addTearDown(fullscreenChanges.listen(changes.add).cancel);
    await tester.pump();

    window.success(true);
    await tester.pump();
    window.success(false);
    await tester.pump();

    expect(changes, [false, true, false]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}

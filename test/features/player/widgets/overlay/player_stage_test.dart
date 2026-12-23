import 'package:filmbuster/presentation/features/player/widgets/overlay/player_stage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (window, arrangement) in const [
    (Size(390, 844), PlayerArrangement.portrait),
    (Size(360, 640), PlayerArrangement.portrait),
    (Size(844, 390), PlayerArrangement.landscape),
    (Size(768, 1024), PlayerArrangement.wide),
    (Size(1440, 900), PlayerArrangement.wide),
  ]) {
    test('a ${window.width.toInt()}x${window.height.toInt()} window is '
        '${arrangement.name}', () {
      expect(PlayerStage.fit(window).arrangement, arrangement);
    });
  }

  for (final window in const [Size(390, 844), Size(360, 640)]) {
    test('upright at ${window.width.toInt()} dp, a 16:9 frame leaves room for '
        'the title above and the controls below', () {
      final frame = PlayerStage.fit(window).videoFrame;

      expect(frame.left, 0);
      expect(frame.width, window.width);
      expect(frame.width / frame.height, closeTo(16 / 9, 0.001));
      expect(frame.top, greaterThanOrEqualTo(PlayerStage.topBarHeight));
      expect(window.height - frame.bottom, greaterThanOrEqualTo(290));
    });
  }

  for (final window in const [
    Size(844, 390),
    Size(768, 1024),
    Size(1440, 900),
  ]) {
    test('at ${window.width.toInt()} dp wide the video has the whole '
        'window', () {
      expect(PlayerStage.fit(window).videoFrame, Offset.zero & window);
    });
  }

  test('a notch pushes the frame below the title bar', () {
    const padding = EdgeInsets.only(top: 200);

    final frame = PlayerStage.fit(
      const Size(390, 844),
      padding: padding,
    ).videoFrame;

    expect(frame.top, 200 + PlayerStage.topBarHeight);
  });

  test('a narrow window too low for controls under the video puts them over '
      'it', () {
    final stage = PlayerStage.fit(const Size(400, 500));

    expect(stage.arrangement, PlayerArrangement.landscape);
    expect(stage.isPortrait, isFalse);
  });
}

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../../core/utils/responsive.dart';

enum PlayerArrangement {
  /// Upright phone: the controls sit under the video.
  portrait,

  /// Phone on its side: the transport floats over the middle of the video.
  landscape,

  /// Tablet or desktop: one row of controls along the bottom.
  wide,
}

/// Where the video and its controls go in a window.
class PlayerStage {
  const PlayerStage._(this.arrangement, this.videoFrame);

  factory PlayerStage.of(BuildContext context) => PlayerStage.fit(
    MediaQuery.sizeOf(context),
    padding: MediaQuery.paddingOf(context),
  );

  factory PlayerStage.fit(Size window, {EdgeInsets padding = EdgeInsets.zero}) {
    final frameHeight = window.width / _frameAspectRatio;
    final roomAbove =
        window.height - padding.bottom - frameHeight - _portraitControlsHeight;
    final titleBottom = padding.top + topBarHeight;

    if (window.width < ResponsiveBreakpoint.medium.minWidth &&
        roomAbove >= titleBottom) {
      final top = math.min(window.height * _portraitFrameTop, roomAbove);
      return PlayerStage._(
        PlayerArrangement.portrait,
        Rect.fromLTWH(0, math.max(top, titleBottom), window.width, frameHeight),
      );
    }
    final isWide =
        window.width >= ResponsiveBreakpoint.medium.minWidth &&
        window.height >= _wideMinHeight;
    return PlayerStage._(
      isWide ? PlayerArrangement.wide : PlayerArrangement.landscape,
      Offset.zero & window,
    );
  }

  static const double topBarHeight = 64;
  static const double _frameAspectRatio = 16 / 9;
  static const double _portraitFrameTop = 0.211;
  static const double _portraitControlsHeight = 290;
  static const double _wideMinHeight = 500;

  final PlayerArrangement arrangement;

  /// Holds the video, letterboxed when its shape differs.
  final Rect videoFrame;

  /// How far above the bottom edge a message keeps the controls readable.
  double get noticeInset => switch (arrangement) {
    PlayerArrangement.portrait => 188,
    PlayerArrangement.landscape => 104,
    PlayerArrangement.wide => 158,
  };

  bool get isPortrait => arrangement == PlayerArrangement.portrait;
}

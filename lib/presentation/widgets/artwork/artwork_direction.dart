import 'package:flutter/widgets.dart';

/// Which part of a film's wide still to keep when a frame crops it.
class ArtworkDirection {
  const ArtworkDirection._({
    this.subject = Alignment.center,
    this.isNarrow = false,
  });

  static const ArtworkDirection _centred = ArtworkDirection._();

  /// The bundled stills that a plain centred crop would spoil. Keyed by
  /// picture, so the same film from another catalogue stays centred.
  static const Map<String, ArtworkDirection> _bundled = {
    'asset:assets/demo/images/sintel-backdrop.webp': ArtworkDirection._(
      subject: Alignment(-0.76, 0),
      isNarrow: true,
    ),
    'asset:assets/demo/images/cosmos-laundromat-backdrop.webp':
        ArtworkDirection._(subject: Alignment(0.9, 0)),
  };

  static ArtworkDirection of(String? path) => _bundled[path] ?? _centred;

  /// Where the subject stands in the still.
  final Alignment subject;

  /// The part that stays in a [frame]. A tall frame keeps the subject; a wide
  /// one cuts little enough off to show the middle.
  Alignment alignmentIn(Size frame) =>
      frame.height > frame.width ? subject : Alignment.center;

  /// Whether the subject stands so far left that text beside the still would
  /// cover it, unless the still takes less of a wide window.
  final bool isNarrow;
}

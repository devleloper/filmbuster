import 'package:flutter/widgets.dart';

import 'ambient_palette.dart';

/// Builds with the colour of a [picture], null until it is known. An answer
/// that arrives for an earlier picture is dropped.
class FilmTone extends StatefulWidget {
  FilmTone({
    super.key,
    required this.picture,
    required this.builder,
    AmbientPalette? palette,
  }) : palette = palette ?? AmbientPalette.shared;

  /// Path of the poster whose colour to use.
  final String? picture;
  final Widget Function(BuildContext context, Color? tone) builder;
  final AmbientPalette palette;

  @override
  State<FilmTone> createState() => _FilmToneState();
}

class _FilmToneState extends State<FilmTone> {
  Color? _tone;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(FilmTone oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.picture != oldWidget.picture ||
        widget.palette != oldWidget.palette) {
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final picture = widget.picture;
    final known = widget.palette.peek(picture);
    if (known != null) {
      _tone = known;
      return;
    }
    final tone = await widget.palette.toneOf(picture);
    if (!mounted || widget.picture != picture) return;
    setState(() => _tone = tone);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _tone);
}

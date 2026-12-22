import 'dart:async';

import 'package:filmbuster/presentation/widgets/ambient/ambient_palette.dart';
import 'package:flutter/painting.dart';

/// Answers for each picture when the test completes it.
class ManualPalette extends AmbientPalette {
  final _answers = <String?, Completer<Color>>{};
  final _known = <String?, Color>{};

  void know(String path, Color tone) => _known[path] = tone;

  void answer(String path, Color tone) => _answers[path]!.complete(tone);

  @override
  Color? peek(String? path) => _known[path];

  @override
  Future<Color> toneOf(String? path) =>
      _answers.putIfAbsent(path, Completer.new).future;
}

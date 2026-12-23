import 'dart:io';

import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Layout tests that measure text need the real font: the default test font
/// draws every glyph as a 1 em square, which hides or invents overflows.
Future<void> loadInter() async {
  final bytes = File('assets/fonts/InterVariable.ttf').readAsBytesSync();
  final loader = FontLoader(AppTextStyles.fontFamily)
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

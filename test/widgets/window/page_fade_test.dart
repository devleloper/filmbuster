import 'dart:ui' as ui;

import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/window/page_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _picture = Color(0xFFFFFFFF);

void main() {
  /// The colours at the top and the bottom of a white picture that fades down
  /// into the page.
  Future<(Color, Color)> pumpFade(
    WidgetTester tester, {
    required bool onGlass,
  }) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Theme(
        data: buildAppTheme(onGlass: onGlass),
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: const SizedBox(
              width: 10,
              height: 100,
              child: PageFade(
                gradient: AppGradients.dissolve,
                child: ColoredBox(color: _picture),
              ),
            ),
          ),
        ),
      ),
    );
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return (await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      ))!;
      Color at(int y) {
        final offset = (y * image.width + 5) * 4;
        return Color.fromARGB(
          bytes.getUint8(offset + 3),
          bytes.getUint8(offset),
          bytes.getUint8(offset + 1),
          bytes.getUint8(offset + 2),
        );
      }

      final ends = (at(0), at(image.height - 1));
      image.dispose();
      return ends;
    }))!;
  }

  testWidgets('a picture sinks into the colour of the page', (tester) async {
    final (top, bottom) = await pumpFade(tester, onGlass: false);

    expect(top, _picture);
    expect(bottom.a, 1);
    expect(bottom.r, closeTo(AppColors.background.r, 0.05));
  });

  testWidgets('on glass a picture ends transparent', (tester) async {
    final (top, bottom) = await pumpFade(tester, onGlass: true);

    expect(top, _picture);
    expect(bottom.a, lessThan(0.05));
  });
}

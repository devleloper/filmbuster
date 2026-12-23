import 'package:filmbuster/presentation/widgets/still/studio_line.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';

void main() {
  testWidgets('screen readers hear the name of the studio as it is written', (
    tester,
  ) async {
    await tester.pumpWidget(inApp(const StudioLine(studio: 'Blender Studio')));

    expect(find.text('BLENDER  STUDIO'), findsOneWidget);
    expect(find.bySemanticsLabel('Blender Studio'), findsOneWidget);
  });
}

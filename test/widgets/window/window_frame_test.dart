import 'package:filmbuster/presentation/widgets/window/window_frame.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = EventChannel('dev.devlet.filmbuster/window_buttons_height');

void main() {
  EdgeInsets? padding;

  Future<void> pumpFrame(WidgetTester tester) => tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(padding: EdgeInsets.only(bottom: 20)),
      child: WindowFrame(
        child: Builder(
          builder: (context) {
            padding = MediaQuery.paddingOf(context);
            return const SizedBox();
          },
        ),
      ),
    ),
  );

  testWidgets(
    'keeps pages clear of the window buttons until the window is fullscreen',
    (tester) async {
      late MockStreamHandlerEventSink window;
      tester.binding.defaultBinaryMessenger.setMockStreamHandler(
        _channel,
        MockStreamHandler.inline(
          onListen: (_, events) {
            window = events;
            events.success(52.0);
          },
        ),
      );

      await pumpFrame(tester);
      await tester.pump();
      expect(padding, const EdgeInsets.only(top: 52, bottom: 20));

      window.success(0.0);
      await tester.pump();
      await tester.pump();
      expect(padding, const EdgeInsets.only(bottom: 20));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'changes nothing on other platforms',
    (tester) async {
      await pumpFrame(tester);
      await tester.pump();

      expect(padding, const EdgeInsets.only(bottom: 20));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}

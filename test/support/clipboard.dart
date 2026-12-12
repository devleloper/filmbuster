import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Collects the text the app puts on the clipboard for the rest of the test.
List<String?> recordClipboard(WidgetTester tester) {
  final copied = <String?>[];
  _onClipboardWrite(tester, copied.add);
  return copied;
}

/// Makes every clipboard write fail for the rest of the test.
void failClipboard(WidgetTester tester) => _onClipboardWrite(
  tester,
  (_) => throw PlatformException(code: 'clipboard_unavailable'),
);

void _onClipboardWrite(WidgetTester tester, void Function(String? text) write) {
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      write((call.arguments as Map<Object?, Object?>)['text'] as String?);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
}

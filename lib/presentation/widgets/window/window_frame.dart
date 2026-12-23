import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Fits the app into the macOS window, which has no title bar: keeps pages
/// clear of the close, minimise and full screen buttons that lie on them.
/// Elsewhere it adds nothing.
class WindowFrame extends StatefulWidget {
  const WindowFrame({super.key, required this.child});

  final Widget child;

  /// Whether the window is made of glass that see-through pages let show.
  static bool get isGlass =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  @override
  State<WindowFrame> createState() => _WindowFrameState();
}

class _WindowFrameState extends State<WindowFrame> {
  static const _buttonsHeightChannel = EventChannel(
    'dev.devlet.filmbuster/window_buttons_height',
  );

  late final Stream<double> _buttonsHeight = WindowFrame.isGlass
      ? _buttonsHeightChannel.receiveBroadcastStream().cast<double>()
      : const Stream.empty();

  @override
  Widget build(BuildContext context) => StreamBuilder<double>(
    stream: _buttonsHeight,
    initialData: 0,
    builder: (context, snapshot) {
      final media = MediaQuery.of(context);
      final top = EdgeInsets.only(top: snapshot.data ?? 0);
      return MediaQuery(
        data: media.copyWith(
          padding: media.padding + top,
          viewPadding: media.viewPadding + top,
        ),
        child: widget.child,
      );
    },
  );
}

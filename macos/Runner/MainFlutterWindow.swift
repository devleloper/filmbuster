import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow, FlutterStreamHandler {
  /// Below this the layout stops being usable: source titles wrap to three or
  /// more lines, the header crowds its actions, and the player controls run out
  /// of room. The responsive system still adapts down to phone widths — this
  /// only stops the desktop window from being squashed past the point where
  /// that adaptation helps.
  private static let minimumContentSize = NSSize(width: 640, height: 560)

  /// The app's background colour, so the window shows no white frame before
  /// Flutter renders its first one.
  private static let launchBackground = NSColor(
    srgbRed: 0x0D / 255.0, green: 0x0D / 255.0, blue: 0x0D / 255.0, alpha: 1)

  private var fullscreenObservers: [NSObjectProtocol] = []

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    flutterViewController.backgroundColor = MainFlutterWindow.launchBackground
    self.backgroundColor = MainFlutterWindow.launchBackground
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    self.contentMinSize = MainFlutterWindow.minimumContentSize

    RegisterGeneratedPlugins(registry: flutterViewController)
    FlutterEventChannel(
      name: "dev.devlet.filmbuster/window_fullscreen",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    ).setStreamHandler(self)

    super.awakeFromNib()
  }

  /// Sends whether the window is fullscreen, now and after every change.
  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    events(styleMask.contains(.fullScreen))
    let changes = [
      (NSWindow.didEnterFullScreenNotification, true),
      (NSWindow.didExitFullScreenNotification, false),
    ]
    fullscreenObservers = changes.map { name, isFullscreen in
      NotificationCenter.default.addObserver(forName: name, object: self, queue: .main) { _ in
        events(isFullscreen)
      }
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    fullscreenObservers.forEach(NotificationCenter.default.removeObserver)
    fullscreenObservers = []
    return nil
  }
}

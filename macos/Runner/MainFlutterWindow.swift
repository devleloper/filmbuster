import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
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

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    flutterViewController.backgroundColor = MainFlutterWindow.launchBackground
    self.backgroundColor = MainFlutterWindow.launchBackground
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    self.contentMinSize = MainFlutterWindow.minimumContentSize

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}

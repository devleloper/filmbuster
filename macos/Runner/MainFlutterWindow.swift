import Cocoa
import FlutterMacOS

/// A window without a title bar: the app fills it to the rounded corners, and
/// its pages lie on glass.
class MainFlutterWindow: NSWindow, NSWindowDelegate {
  /// Below this the layout stops being usable: source titles wrap to three or
  /// more lines, the header crowds its actions, and the player controls run out
  /// of room. The responsive system still adapts down to phone widths — this
  /// only stops the desktop window from being squashed past the point where
  /// that adaptation helps.
  private static let minimumContentSize = NSSize(width: 650, height: 560)

  /// The app's background colour, see-through but dense enough to keep text
  /// readable over a white desktop.
  private static let pageColor = NSColor(srgbRed: 0.051, green: 0.051, blue: 0.051, alpha: 0.82)

  private let dragStrip = DragStrip()

  /// Height of the strip that holds the close, minimise and full screen
  /// buttons, with as much room below them as above. Falls back to 38 pt when
  /// queried before AppKit finishes laying out the toolbar.
  private var buttonsHeight: CGFloat {
    guard let button = standardWindowButton(.closeButton) else { return 38 }
    let measured = 2 * (frame.height - button.convert(button.bounds, to: nil).midY)
    return max(measured, 38)
  }

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    flutterViewController.backgroundColor = MainFlutterWindow.pageColor
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.contentMinSize = MainFlutterWindow.minimumContentSize
    self.delegate = self
    removeTitleBar()
    addGlass(to: flutterViewController.view)
    addDragStrip(to: flutterViewController.view)

    RegisterGeneratedPlugins(registry: flutterViewController)
    let messenger = flutterViewController.engine.binaryMessenger
    FlutterEventChannel(
      name: "dev.devlet.filmbuster/window_fullscreen", binaryMessenger: messenger
    ).setStreamHandler(FullscreenStream(of: self) { $0 })
    FlutterEventChannel(
      name: "dev.devlet.filmbuster/window_buttons_height", binaryMessenger: messenger
    ).setStreamHandler(FullscreenStream(of: self) { [weak self] isFullscreen in
      guard let self, !isFullscreen else { return 0.0 }
      return Double(self.buttonsHeight)
    })

    super.awakeFromNib()
  }

  /// Lets the app draw under the window's buttons. The empty toolbar gives the
  /// window the larger corners and the buttons more room from the edge.
  private func removeTitleBar() {
    styleMask.insert(.fullSizeContentView)
    titlebarAppearsTransparent = true
    titleVisibility = .hidden
    titlebarSeparatorStyle = .none
    toolbar = NSToolbar()
    toolbarStyle = .unifiedCompact
    isOpaque = false
    backgroundColor = .clear
    appearance = NSAppearance(named: .darkAqua)
    layoutIfNeeded()
  }

  /// Puts glass that lets the desktop shine through behind the app. It lies
  /// inside the app's own view: a Flutter view controller nested in another one
  /// gets no clicks.
  private func addGlass(to view: NSView) {
    let glass = makeGlass()
    glass.frame = view.bounds
    glass.autoresizingMask = [.width, .height]
    view.addSubview(glass, positioned: .below, relativeTo: nil)
  }

  private func makeGlass() -> NSView {
    if #available(macOS 26.0, *) {
      let glass = NSGlassEffectView()
      glass.cornerRadius = 0
      return glass
    }
    let blur = NSVisualEffectView()
    blur.material = .underWindowBackground
    blur.blendingMode = .behindWindow
    blur.state = .followsWindowActiveState
    return blur
  }

  private func addDragStrip(to view: NSView) {
    let height = buttonsHeight
    dragStrip.frame = NSRect(
      x: 0, y: view.bounds.height - height, width: view.bounds.width, height: height)
    dragStrip.autoresizingMask = [.width, .minYMargin]
    view.addSubview(dragStrip)
  }

  /// Keeps the toolbar off the app in fullscreen; it comes with the menu bar.
  func window(
    _ window: NSWindow,
    willUseFullScreenPresentationOptions proposedOptions: NSApplication.PresentationOptions
  ) -> NSApplication.PresentationOptions {
    proposedOptions.union(.autoHideToolbar)
  }

  func windowDidEnterFullScreen(_ notification: Notification) {
    dragStrip.isHidden = true
  }

  func windowDidExitFullScreen(_ notification: Notification) {
    dragStrip.isHidden = false
    updateDragStripFrame()
  }

  func windowDidResize(_ notification: Notification) {
    updateDragStripFrame()
  }

  private func updateDragStripFrame() {
    guard let view = contentViewController?.view else { return }
    let height = buttonsHeight
    dragStrip.frame = NSRect(
      x: 0, y: view.bounds.height - height, width: view.bounds.width, height: height)
  }
}

/// Moves the window like a title bar does, also over the app's own content.
private class DragStrip: NSView {
  override func mouseDown(with event: NSEvent) {
    if event.clickCount == 2 {
      performTitleBarDoubleClick()
    } else {
      window?.performDrag(with: event)
    }
  }

  /// Does what the system settings choose for a double click on a title bar.
  private func performTitleBarDoubleClick() {
    switch UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") {
    case "None": break
    case "Minimize": window?.performMiniaturize(nil)
    default: window?.performZoom(nil)
    }
  }
}

/// Sends a value that depends on whether the window is fullscreen, now and
/// after every change.
private class FullscreenStream: NSObject, FlutterStreamHandler {
  private weak var window: NSWindow?
  private let value: (Bool) -> Any
  private var observers: [NSObjectProtocol] = []

  init(of window: NSWindow, value: @escaping (Bool) -> Any) {
    self.window = window
    self.value = value
  }

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    guard let window else { return nil }
    let value = self.value
    events(value(window.styleMask.contains(.fullScreen)))
    let changes = [
      (NSWindow.didEnterFullScreenNotification, true),
      (NSWindow.didExitFullScreenNotification, false),
    ]
    observers = changes.map { name, isFullscreen in
      NotificationCenter.default.addObserver(forName: name, object: window, queue: .main) { _ in
        events(value(isFullscreen))
      }
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    observers.forEach(NotificationCenter.default.removeObserver)
    observers = []
    return nil
  }
}

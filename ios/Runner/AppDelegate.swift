import AVFoundation
import AVKit
import Flutter
import Speech
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var speechChannel: FlutterMethodChannel?
  private var airPlayChannel: FlutterMethodChannel?
  private var speechBridge: NativeSpeechBridge?
  private weak var routePickerView: AVRoutePickerView?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    configureAudioSessionForAirPlay()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    let speech = FlutterMethodChannel(name: "dev.filmbuster/speech", binaryMessenger: messenger)
    let bridge = NativeSpeechBridge(channel: speech)
    speechBridge = bridge
    speechChannel = speech
    speech.setMethodCallHandler { call, result in
      bridge.handle(call: call, result: result)
    }

    let airPlay = FlutterMethodChannel(name: "dev.filmbuster/airplay", binaryMessenger: messenger)
    airPlayChannel = airPlay
    airPlay.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "isAvailable":
        result(true)
      case "showPicker":
        DispatchQueue.main.async {
          result(self?.triggerAirPlayPicker() ?? false)
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func configureAudioSessionForAirPlay() {
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback, mode: .moviePlayback, options: [.allowAirPlay])
      try session.setActive(true)
    } catch {
      // Non-fatal: playback still continues if session activation is deferred.
    }
  }

  private func triggerAirPlayPicker() -> Bool {
    guard let root = window?.rootViewController?.view else { return false }
    let picker: AVRoutePickerView
    if let existing = routePickerView {
      picker = existing
    } else {
      let created = AVRoutePickerView(frame: CGRect(x: -100, y: -100, width: 1, height: 1))
      created.prioritizesVideoDevices = true
      created.alpha = 0.01
      root.addSubview(created)
      routePickerView = created
      picker = created
    }
    for subview in picker.subviews {
      if let button = subview as? UIButton {
        button.sendActions(for: .touchUpInside)
        return true
      }
    }
    return false
  }
}

private final class NativeSpeechBridge {
  private let channel: FlutterMethodChannel
  private let audioEngine = AVAudioEngine()
  private var recognizer: SFSpeechRecognizer?
  private var request: SFSpeechAudioBufferRecognitionRequest?
  private var task: SFSpeechRecognitionTask?
  private var terminalSent = false

  init(channel: FlutterMethodChannel) {
    self.channel = channel
  }

  func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isAvailable":
      let args = call.arguments as? [String: Any]
      let localeId = args?["locale"] as? String ?? "en-US"
      let rec = SFSpeechRecognizer(locale: Locale(identifier: localeId))
      result(rec?.isAvailable ?? false)
    case "start":
      let args = call.arguments as? [String: Any]
      let localeId = args?["locale"] as? String ?? "en-US"
      start(localeId: localeId, result: result)
    case "stop":
      stop()
      result(nil)
    case "cancel":
      cancel()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func start(localeId: String, result: @escaping FlutterResult) {
    cancel()
    terminalSent = false
    SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
      guard let self else { return }
      guard authStatus == .authorized else {
        DispatchQueue.main.async {
          self.emitError("not-allowed")
          result(FlutterError(code: "not-allowed", message: "Speech permission denied", details: nil))
        }
        return
      }
      AVAudioSession.sharedInstance().requestRecordPermission { granted in
        DispatchQueue.main.async {
          guard granted else {
            self.emitError("not-allowed")
            result(FlutterError(code: "not-allowed", message: "Microphone permission denied", details: nil))
            return
          }
          self.beginRecognition(localeId: localeId, result: result)
        }
      }
    }
  }

  private func beginRecognition(localeId: String, result: @escaping FlutterResult) {
    guard let rec = SFSpeechRecognizer(locale: Locale(identifier: localeId)), rec.isAvailable else {
      emitError("unavailable")
      result(FlutterError(code: "unavailable", message: "Speech recognizer unavailable", details: nil))
      return
    }
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker, .allowAirPlay])
      try session.setActive(true, options: .notifyOthersOnDeactivation)

      let req = SFSpeechAudioBufferRecognitionRequest()
      req.shouldReportPartialResults = true
      recognizer = rec
      request = req

      let input = audioEngine.inputNode
      let format = input.outputFormat(forBus: 0)
      input.removeTap(onBus: 0)
      input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
        self?.request?.append(buffer)
        if let channelData = buffer.floatChannelData?[0] {
          let frameCount = Int(buffer.frameLength)
          if frameCount > 0 {
            var sum: Float = 0
            for i in 0..<frameCount { sum += abs(channelData[i]) }
            let level = min(1.0, max(0.0, (sum / Float(frameCount)) * 8.0))
            DispatchQueue.main.async {
              self?.channel.invokeMethod("onSoundLevel", arguments: Double(level))
            }
          }
        }
      }

      audioEngine.prepare()
      try audioEngine.start()
      task = rec.recognitionTask(with: req) { [weak self] res, err in
        guard let self else { return }
        if let res {
          let text = res.bestTranscription.formattedString
          DispatchQueue.main.async {
            if res.isFinal && !self.terminalSent {
              self.terminalSent = true
              self.stopAudio()
              self.channel.invokeMethod("onFinal", arguments: text)
            } else if !self.terminalSent {
              self.channel.invokeMethod("onPartial", arguments: text)
            }
          }
        }
        if let err, !self.terminalSent {
          self.terminalSent = true
          DispatchQueue.main.async {
            self.stopAudio()
            self.emitError(err.localizedDescription)
          }
        }
      }
      result(nil)
    } catch {
      stopAudio()
      emitError(error.localizedDescription)
      result(FlutterError(code: "error", message: error.localizedDescription, details: nil))
    }
  }

  private func stop() {
    request?.endAudio()
    stopAudio()
  }

  private func cancel() {
    terminalSent = true
    task?.cancel()
    task = nil
    request?.endAudio()
    request = nil
    stopAudio()
  }

  private func stopAudio() {
    if audioEngine.isRunning {
      audioEngine.stop()
    }
    audioEngine.inputNode.removeTap(onBus: 0)
  }

  private func emitError(_ code: String) {
    channel.invokeMethod("onError", arguments: code)
  }
}

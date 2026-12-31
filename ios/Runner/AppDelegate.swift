import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var audioPlayer: AVAudioPlayer?
  private var audioChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // v1.9：背景音乐播放器通道（AVAudioPlayer，纯本地文件播放，支持后台继续播放）
    // 注意：FlutterPluginRegistry.registrarForPlugin 在 Swift 里返回可选值，必须先解包。
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "OffPlayAudio") else { return }
    let channel = FlutterMethodChannel(name: "offplay/audio", binaryMessenger: registrar.messenger())
    audioChannel = channel
    channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
      guard let self = self else {
        result(false)
        return
      }
      switch call.method {
      case "play":
        let args = call.arguments as? [String: Any]
        let path = (args?["path"] as? String) ?? ""
        result(self.playAudio(path))
      case "pause":
        self.audioPlayer?.pause()
        result(true)
      case "resume":
        self.audioPlayer?.play()
        result(true)
      case "stop":
        self.stopAudio()
        result(true)
      case "setVolume":
        let args = call.arguments as? [String: Any]
        let v = (args?["volume"] as? Double) ?? 1.0
        self.audioPlayer?.volume = Float(v)
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func playAudio(_ path: String) -> [String: Any] {
    stopAudio()
    if path.isEmpty || !FileManager.default.fileExists(atPath: path) {
      return ["ok": false, "error": "文件不存在"]
    }
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback, mode: .default)
      try session.setActive(true)
      let player = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
      player.delegate = self
      player.prepareToPlay()
      player.play()
      audioPlayer = player
      return ["ok": true, "duration": Int(player.duration * 1000.0)]
    } catch {
      return ["ok": false, "error": error.localizedDescription]
    }
  }

  private func stopAudio() {
    audioPlayer?.stop()
    audioPlayer?.delegate = nil
    audioPlayer = nil
  }
}

extension AppDelegate: AVAudioPlayerDelegate {
  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    if flag {
      audioChannel?.invokeMethod("onComplete", arguments: nil)
    } else {
      audioChannel?.invokeMethod("onError", arguments: nil)
    }
  }

  func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
    audioChannel?.invokeMethod("onError", arguments: nil)
  }
}

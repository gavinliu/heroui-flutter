import CoreText
import Flutter
import UIKit

final class ShowcaseGlassCloseFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "dev.heroui.example/showcase_glass_close"

  static var isAvailable: Bool {
    #if compiler(>=6.2)
    if #available(iOS 26.0, *) { return true }
    #endif
    return false
  }

  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier id: Int64,
              arguments: Any?) -> FlutterPlatformView {
    ShowcaseGlassClose(frame: frame, id: id, color: arguments as? NSNumber, messenger: messenger)
  }
}

private final class ShowcaseGlassClose: NSObject, FlutterPlatformView {
  private let container = UIView()
  private let glass = InteractiveGlassView(effect: nil)
  private let icon = UILabel()
  private let channel: FlutterMethodChannel

  private static let iconFont: UIFont? = {
    let key = FlutterDartProject.lookupKey(forAsset: "assets/fonts/PreviewIonicons.ttf")
    let bundles = [Bundle.main, Bundle(identifier: "io.flutter.flutter.app")].compactMap { $0 }
    for bundle in bundles {
      let url = bundle.bundleURL.appendingPathComponent(key)
      guard let source = CGDataProvider(url: url as CFURL),
            let font = CGFont(source), let name = font.postScriptName else { continue }
      CTFontManagerRegisterGraphicsFont(font, nil)
      return UIFont(name: name as String, size: 24)
    }
    return nil
  }()

  init(frame: CGRect, id: Int64, color: NSNumber?, messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "\(ShowcaseGlassCloseFactory.viewType)/\(id)",
                                   binaryMessenger: messenger)
    super.init()
    container.frame = frame
    container.accessibilityElementsHidden = true
    glass.frame = container.bounds
    glass.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    container.addSubview(glass)

    let control = GlassCloseTouchControl(frame: glass.bounds)
    control.layoutView = container
    control.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    control.addTarget(self, action: #selector(close(_:event:)), for: .touchUpInside)
    glass.contentView.addSubview(control)

    icon.frame = control.bounds
    icon.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    icon.textAlignment = .center
    icon.font = Self.iconFont ?? .systemFont(ofSize: 24)
    icon.text = Self.iconFont == nil ? "×" : "\u{f24a}"
    icon.isUserInteractionEnabled = false
    control.addSubview(icon)
    setColor(color)

    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "setColor" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.setColor(call.arguments as? NSNumber)
      result(nil)
    }
  }

  private func setColor(_ value: NSNumber?) {
    guard let argb = value?.uint32Value else { return }
    icon.textColor = UIColor(
      red: CGFloat((argb >> 16) & 0xff) / 255,
      green: CGFloat((argb >> 8) & 0xff) / 255,
      blue: CGFloat(argb & 0xff) / 255,
      alpha: CGFloat((argb >> 24) & 0xff) / 255)
  }

  @objc private func close(_ sender: UIControl, event: UIEvent) {
    guard let touch = event.touches(for: sender)?.first,
          container.bounds.contains(touch.location(in: container)) else { return }
    channel.invokeMethod("close", arguments: nil)
  }

  func view() -> UIView { container }

  deinit {
    channel.setMethodCallHandler(nil)
  }
}

private final class GlassCloseTouchControl: UIControl {
  weak var layoutView: UIView?

  override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
    // The lens can move and grow while active, but the tap target stays in its layout bounds.
    guard let layoutView, layoutView.bounds.contains(touch.location(in: layoutView)) else {
      return false
    }
    return super.beginTracking(touch, with: event)
  }
}

final class InteractiveGlassView: UIVisualEffectView {
  override func layoutSubviews() {
    super.layoutSubviews()
    #if compiler(>=6.2)
    if #available(iOS 26.0, *), effect == nil, window != nil, !bounds.isEmpty {
      let glass = UIGlassEffect(style: .regular)
      glass.isInteractive = true
      effect = glass
      cornerConfiguration = .capsule()
    }
    #endif
  }

  override func willMove(toWindow newWindow: UIWindow?) {
    if newWindow == nil { effect = nil }
    super.willMove(toWindow: newWindow)
  }

  override func didMoveToWindow() {
    super.didMoveToWindow()
    if window != nil { setNeedsLayout() }
  }
}

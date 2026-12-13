import CoreText
import Flutter
import UIKit

final class PreviewToolbarActionFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "dev.heroui.example/toolbar_glass_action"

  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier id: Int64,
              arguments: Any?) -> FlutterPlatformView {
    if (arguments as? [String: Any])?["symbol"] != nil {
      return PreviewBackHistoryAction(frame: frame, id: id, arguments: arguments, messenger: messenger)
    }
    return PreviewToolbarAction(frame: frame, id: id, arguments: arguments, messenger: messenger)
  }
}

private final class PreviewToolbarAction: NSObject, FlutterPlatformView {
  private let glass = InteractiveGlassView(effect: nil)
  private let glyphs = UIView()
  private let impact = UIImpactFeedbackGenerator(style: .light)
  private let channel: FlutterMethodChannel
  private var current: (label: UILabel, font: String, codePoint: UInt32)?

  private static var fonts: [String: UIFont] = [:]

  private static func font(named name: String) -> UIFont? {
    if let registered = fonts[name] { return registered }
    let key = FlutterDartProject.lookupKey(forAsset: "assets/fonts/\(name).ttf")
    let bundles = [Bundle.main, Bundle(identifier: "io.flutter.flutter.app")].compactMap { $0 }
    for bundle in bundles {
      let url = bundle.bundleURL.appendingPathComponent(key)
      guard let source = CGDataProvider(url: url as CFURL),
            let graphicsFont = CGFont(source), let postScriptName = graphicsFont.postScriptName else {
        continue
      }
      CTFontManagerRegisterGraphicsFont(graphicsFont, nil)
      let registered = UIFont(name: postScriptName as String, size: 20)
      fonts[name] = registered
      return registered
    }
    return nil
  }

  init(frame: CGRect, id: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "\(PreviewToolbarActionFactory.viewType)/\(id)",
                                   binaryMessenger: messenger)
    super.init()
    glass.frame = frame
    glass.accessibilityElementsHidden = true

    let control = PreviewToolbarTouchControl(frame: glass.bounds)
    control.onPressChange = { [weak self] pressed in self?.setPressed(pressed) }
    control.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    glass.contentView.addSubview(control)
    glyphs.frame = control.bounds
    glyphs.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    glyphs.isUserInteractionEnabled = false
    control.addSubview(glyphs)
    configure(arguments)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "configure" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.configure(call.arguments)
      result(nil)
    }
  }

  private func activate() {
    channel.invokeMethod("activate", arguments: nil)
  }

  private func setPressed(_ pressed: Bool) {
    if pressed {
      glyphs.layer.removeAllAnimations()
      glyphs.alpha = 0.8
      impact.impactOccurred()
    } else {
      UIView.animate(withDuration: 0.25, delay: 0,
                     options: [.beginFromCurrentState, .allowUserInteraction, .curveEaseInOut]) {
        self.glyphs.alpha = 1
      }
      activate()
    }
  }

  private func configure(_ arguments: Any?) {
    guard let values = arguments as? [String: Any],
          let argb = (values["color"] as? NSNumber)?.uint32Value else { return }

    let color = UIColor(red: CGFloat((argb >> 16) & 0xff) / 255,
                        green: CGFloat((argb >> 8) & 0xff) / 255,
                        blue: CGFloat(argb & 0xff) / 255,
                        alpha: CGFloat((argb >> 24) & 0xff) / 255)
    guard let fontName = values["font"] as? String,
          let codePoint = (values["codePoint"] as? NSNumber)?.uint32Value,
          let symbol = UnicodeScalar(codePoint) else { return }
    glyphs.isHidden = values["hideGlyph"] as? Bool == true
    if let current, current.font == fontName, current.codePoint == codePoint {
      current.label.textColor = color
      return
    }

    let label = UILabel(frame: glyphs.bounds)
    label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    label.textAlignment = .center
    label.font = Self.font(named: fontName) ?? .systemFont(ofSize: 20)
    label.text = String(symbol)
    label.textColor = color
    let old = current?.label
    current = (label, fontName, codePoint)
    glyphs.addSubview(label)

    guard let old, values["reduceMotion"] as? Bool != true else {
      old?.removeFromSuperview()
      return
    }

    CATransaction.begin()
    CATransaction.setCompletionBlock { old.removeFromSuperview() }
    old.layer.opacity = 0
    animate(layer: old.layer, keyPath: "opacity", from: 1, to: 0)
    animate(layer: label.layer, keyPath: "transform.scale", from: 0, to: 1)
    CATransaction.commit()
  }

  private func animate(layer: CALayer, keyPath: String, from: Double, to: Double) {
    let animation = CAKeyframeAnimation(keyPath: keyPath)
    animation.duration = 0.3
    animation.values = (0...30).map { step in
      let t = Double(step) / 30
      let fraction = t < 0.5 ? 2 * t * t : 1 - 2 * (1 - t) * (1 - t)
      return from + (to - from) * fraction
    }
    layer.add(animation, forKey: keyPath)
  }

  func view() -> UIView { glass }

  deinit {
    channel.setMethodCallHandler(nil)
  }
}

private final class PreviewBackHistoryAction: NSObject, FlutterPlatformView, UINavigationControllerDelegate {
  private struct Destination: Equatable {
    let id: NSNumber
    let title: String
  }

  private let host = PreviewHistoryNavigationView()
  private let channel: FlutterMethodChannel
  private var history: [Destination]?
  private var destinations: [UIViewController: NSNumber] = [:]

  init(frame: CGRect, id: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "\(PreviewToolbarActionFactory.viewType)/\(id)",
                                   binaryMessenger: messenger)
    super.init()
    host.frame = frame
    host.accessibilityElementsHidden = true
    let navigation = host.navigation
    navigation.delegate = self
    navigation.interactivePopGestureRecognizer?.isEnabled = false
    if #available(iOS 26.0, *) {
      navigation.interactiveContentPopGestureRecognizer?.isEnabled = false
    }

    let appearance = UINavigationBarAppearance()
    appearance.configureWithTransparentBackground()
    // The Flutter toolbar supplies the title and background. UIKit supplies Back.
    appearance.titleTextAttributes = [.foregroundColor: UIColor.clear]
    navigation.navigationBar.standardAppearance = appearance
    navigation.navigationBar.scrollEdgeAppearance = appearance
    navigation.navigationBar.compactAppearance = appearance

    configure(arguments)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "configure" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.configure(call.arguments)
      result(nil)
    }
  }

  private func configure(_ arguments: Any?) {
    guard let values = arguments as? [String: Any] else { return }
    if let argb = (values["color"] as? NSNumber)?.uint32Value {
      host.navigation.navigationBar.tintColor = UIColor(
        red: CGFloat((argb >> 16) & 0xff) / 255,
        green: CGFloat((argb >> 8) & 0xff) / 255,
        blue: CGFloat(argb & 0xff) / 255,
        alpha: CGFloat((argb >> 24) & 0xff) / 255)
    }
    let history = (values["history"] as? [[String: Any]] ?? []).compactMap { item -> Destination? in
      guard let id = item["id"] as? NSNumber, let title = item["title"] as? String else { return nil }
      return Destination(id: id, title: title)
    }
    guard history != self.history else { return }
    self.history = history

    destinations.removeAll()
    var pages = history.reversed().map { entry in
      let page = makePage(title: entry.title)
      destinations[page] = entry.id
      return page
    }
    // An outgoing toolbar can still be drawn after its Flutter route is removed.
    if pages.isEmpty { pages.append(makePage()) }
    pages.append(makePage())
    host.navigation.setViewControllers(pages, animated: false)
  }

  private func makePage(title: String? = nil) -> UIViewController {
    let page = UIViewController()
    page.title = title
    page.view.backgroundColor = .clear
    page.navigationItem.backButtonDisplayMode = .minimal
    return page
  }

  func navigationController(_ navigationController: UINavigationController,
                            willShow viewController: UIViewController, animated: Bool) {
    if let id = destinations[viewController] {
      channel.invokeMethod("selectHistory", arguments: id)
    }
  }

  func view() -> UIView { host }

  deinit {
    channel.setMethodCallHandler(nil)
  }
}

private final class PreviewHistoryNavigationView: UIView {
  let navigation = UINavigationController()

  override func didMoveToWindow() {
    super.didMoveToWindow()
    if window == nil {
      if navigation.parent != nil {
        navigation.willMove(toParent: nil)
        navigation.view.removeFromSuperview()
        navigation.removeFromParent()
      }
      return
    }
    if navigation.parent == nil, let parent = viewController {
      parent.addChild(navigation)
      navigation.view.backgroundColor = .clear
      addSubview(navigation.view)
      navigation.didMove(toParent: parent)
      setNeedsLayout()
    }
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    guard let window else { return }
    var viewport = convert(window.bounds, from: window)
    let leadingOffset = (bounds.width - 44) / 2 - 16
    // UIKit needs the full viewport for menu placement. Keep its Back item
    // centered in this slot even if Flutter is translating the route.
    viewport.origin.x = effectiveUserInterfaceLayoutDirection == .rightToLeft
      ? bounds.width - viewport.width - leadingOffset
      : leadingOffset
    navigation.view.frame = viewport
  }

  private var viewController: UIViewController? {
    var responder = next
    while let current = responder {
      if let controller = current as? UIViewController { return controller }
      responder = current.next
    }
    return nil
  }
}

private final class PreviewToolbarTouchControl: UIControl {
  var onPressChange: ((Bool) -> Void)?
  private var pressed = false

  override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
    setPressed(true)
    return true
  }

  override func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
    let retention = bounds.inset(by: UIEdgeInsets(top: -32, left: -32, bottom: -42, right: -32))
    setPressed(retention.contains(touch.location(in: self)))
    return true
  }

  override func endTracking(_ touch: UITouch?, with event: UIEvent?) {
    setPressed(false)
  }

  override func cancelTracking(with event: UIEvent?) {
    setPressed(false)
  }

  private func setPressed(_ pressed: Bool) {
    guard self.pressed != pressed else { return }
    self.pressed = pressed
    onPressChange?(pressed)
  }
}

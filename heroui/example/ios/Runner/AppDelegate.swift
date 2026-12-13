import Flutter
import ObjectiveC
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var inputKeyboard: FlutterMethodChannel?
  private var inputKeyboardVisible = false
  private var keyboardInsets: FlutterMethodChannel?
  private var presentationAccessibility: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    _ = FlutterStatusBarWorkaround.install
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let registrar = engineBridge.applicationRegistrar
    registrar.register(PreviewToolbarActionFactory(messenger: registrar.messenger()),
                       withId: PreviewToolbarActionFactory.viewType)
    if ShowcaseGlassCloseFactory.isAvailable {
      registrar.register(ShowcaseGlassCloseFactory(messenger: registrar.messenger()),
                         withId: ShowcaseGlassCloseFactory.viewType)
    }
    inputKeyboard = FlutterMethodChannel(
      name: "dev.heroui.example/input_keyboard",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    keyboardInsets = FlutterMethodChannel(
      name: "dev.heroui.example/keyboard_insets", binaryMessenger: registrar.messenger())
    presentationAccessibility = FlutterMethodChannel(
      name: "dev.heroui.example/presentation_accessibility",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    presentationAccessibility?.setMethodCallHandler { call, result in
      switch call.method {
      case "reduceMotion":
        result(UIAccessibility.isReduceMotionEnabled)
      case "reduceTransparency":
        result(UIAccessibility.isReduceTransparencyEnabled)
      case "liquidGlassNavigation":
        result(ShowcaseGlassCloseFactory.isAvailable)
      case "nativeBackHistory":
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    FlutterMethodChannel(
      name: "dev.heroui.example/back_swipe",
      binaryMessenger: registrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "decision" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let arguments = call.arguments as? [String: Any],
        let startedAt = arguments["startedAt"] as? Int64,
        let rightToLeft = arguments["rightToLeft"] as? Bool else {
        result(nil)
        return
      }
      let scene = UIApplication.shared.connectedScenes
        .first(where: { $0.activationState == .foregroundActive })?.delegate as? SceneDelegate
      result(scene?.backSwipeDecision(startedAt: startedAt, rightToLeft: rightToLeft))
    }
    FlutterMethodChannel(
      name: "dev.heroui.example/system_alert",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "show" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let arguments = call.arguments as? [String: String],
        let title = arguments["title"],
        let scene = UIApplication.shared.connectedScenes
          .compactMap({ $0 as? UIWindowScene })
          .first(where: { $0.activationState == .foregroundActive }),
        let controller = scene.keyWindow?.rootViewController,
        controller.presentedViewController == nil
      else {
        result(false)
        return
      }
      let alert = UIAlertController(title: title, message: arguments["message"], preferredStyle: .alert)
      let ok = Bundle(for: UIApplication.self).localizedString(forKey: "OK", value: "OK", table: nil)
      alert.addAction(UIAlertAction(title: ok, style: .cancel))
      controller.present(alert, animated: !UIAccessibility.isReduceMotionEnabled)
      result(true)
    }
    FlutterMethodChannel(
      name: "dev.heroui.example/slider_number_format",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler(formatSliderValues)
    let notifications = NotificationCenter.default
    notifications.addObserver(self, selector: #selector(reduceTransparencyChanged),
      name: UIAccessibility.reduceTransparencyStatusDidChangeNotification, object: nil)
    notifications.addObserver(self, selector: #selector(reduceTransparencyChanged),
      name: UIApplication.didBecomeActiveNotification, object: nil)
    notifications.addObserver(self, selector: #selector(keyboardWillShow(_:)),
      name: UIResponder.keyboardWillShowNotification, object: nil)
    notifications.addObserver(self, selector: #selector(keyboardWillHide(_:)),
      name: UIResponder.keyboardWillHideNotification, object: nil)
    notifications.addObserver(self, selector: #selector(keyboardDidShow(_:)),
      name: UIResponder.keyboardDidShowNotification, object: nil)
    notifications.addObserver(self, selector: #selector(keyboardWillChangeFrame(_:)),
      name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    notifications.addObserver(self, selector: #selector(keyboardDidHide),
      name: UIResponder.keyboardDidHideNotification, object: nil)
  }

  @objc private func reduceTransparencyChanged() {
    presentationAccessibility?.invokeMethod(
      "reduceTransparency", arguments: UIAccessibility.isReduceTransparencyEnabled)
  }

  @objc private func keyboardWillShow(_ notification: Notification) {
    if !inputKeyboardVisible {
      inputKeyboard?.invokeMethod("visibility", arguments: false)
    }
  }

  @objc private func keyboardWillHide(_ notification: Notification) {
    inputKeyboardVisible = false
    inputKeyboard?.invokeMethod("visibility", arguments: false)
  }

  @objc private func keyboardDidShow(_ notification: Notification) {
    inputKeyboardVisible = true
    inputKeyboard?.invokeMethod("visibility", arguments: true)
  }

  @objc private func keyboardWillChangeFrame(_ notification: Notification) {
    guard
      notification.userInfo?[UIResponder.keyboardIsLocalUserInfoKey] as? Bool != false,
      let endFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
      let window = UIApplication.shared.connectedScenes
        .compactMap({ $0 as? UIWindowScene })
        .first(where: { $0.activationState == .foregroundActive })?.keyWindow
    else { return }
    let frame = window.convert(endFrame, from: window.screen.coordinateSpace)
    let overlap = window.bounds.intersection(frame)
    if !overlap.isEmpty && frame.maxY >= window.bounds.maxY {
      // Flutter supplies the current inset. Keep the destination through dismissal.
      keyboardInsets?.invokeMethod("targetInset", arguments: Double(overlap.height))
    }
  }

  @objc private func keyboardDidHide() {
    keyboardInsets?.invokeMethod("targetInset", arguments: nil)
  }

}

private enum FlutterStatusBarWorkaround {
  static let install: Void = {
    // Keep FlutterViewController's status bar receiver eligible when a scroll
    // view is exposed to accessibility. See flutter/flutter#191565.
    guard let scrollViewClass = NSClassFromString("FlutterSemanticsScrollView") as? UIScrollView.Type
    else { return }
    let selector = #selector(UIView.didMoveToWindow)
    guard let method = class_getInstanceMethod(scrollViewClass, selector) else { return }

    typealias Callback = @convention(c) (UIScrollView, Selector) -> Void
    let original = unsafeBitCast(method_getImplementation(method), to: Callback.self)
    let replacement: @convention(block) (UIScrollView) -> Void = { scrollView in
      original(scrollView, selector)
      scrollView.scrollsToTop = false
    }
    class_replaceMethod(
      scrollViewClass, selector, imp_implementationWithBlock(replacement),
      method_getTypeEncoding(method))
  }()
}

private func formatSliderValues(_ call: FlutterMethodCall, _ result: FlutterResult) {
  guard call.method == "format" else {
    result(FlutterMethodNotImplemented)
    return
  }
  guard let arguments = call.arguments as? [String: Any],
        let values = arguments["values"] as? [Double],
        let localeTag = arguments["locale"] as? String else {
    result(FlutterError(code: "invalid_arguments", message: "Expected values and a locale", details: nil))
    return
  }
  let locale = Locale(identifier: localeTag)
  let number = NumberFormatter()
  number.locale = locale
  switch arguments["format"] as? String {
  case "percent":
    number.numberStyle = .percent
    result(values.map { number.string(from: NSNumber(value: $0)) ?? "\($0)" })
  case "currency":
    number.numberStyle = .currency
    number.locale = Locale(identifier: "\(localeTag)@currency=USD")
    // The native example uses US$ for the French USD symbol on Apple platforms.
    if number.currencySymbol == "$US" { number.currencySymbol = "US$" }
    number.minimumFractionDigits = 2
    number.maximumFractionDigits = 2
    result(values.map { number.string(from: NSNumber(value: $0)) ?? "\($0)" })
  case "celsius":
    number.maximumFractionDigits = 1
    let measure = MeasurementFormatter()
    measure.locale = locale
    measure.unitStyle = .short
    measure.numberFormatter = number
    result(values.map { measure.string(from: Measurement(value: $0, unit: UnitTemperature.celsius)) })
  default:
    result(FlutterMethodNotImplemented)
  }
}

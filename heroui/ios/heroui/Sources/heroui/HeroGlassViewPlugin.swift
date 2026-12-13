import Flutter
import UIKit

public final class HeroGlassViewPlugin: NSObject, FlutterPlugin {
    private let sheetPan: SheetPanObserver
    private let sheetKeyboard: SheetKeyboardObserver?

    private init(registrar: FlutterPluginRegistrar) {
        let messenger = registrar.messenger()
        sheetPan = SheetPanObserver(registrar: registrar)
        if #available(iOS 26.0, *) {
            sheetKeyboard = SheetKeyboardObserver(messenger: messenger)
        } else {
            sheetKeyboard = nil
        }
        super.init()
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        registrar.register(GlassViewFactory(messenger: registrar.messenger()),
                           withId: GlassViewFactory.viewType)
        registrar.publish(HeroGlassViewPlugin(registrar: registrar))
    }
}

private final class SheetKeyboardObserver: NSObject {
    private let channel: FlutterMethodChannel

    init(messenger: FlutterBinaryMessenger) {
        channel = FlutterMethodChannel(name: "dev.heroui/sheet_keyboard", binaryMessenger: messenger)
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillChange(_:)),
            name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    }

    @objc private func keyboardWillChange(_ notification: Notification) {
        guard let info = notification.userInfo,
              (info[UIResponder.keyboardIsLocalUserInfoKey] as? Bool) != false,
              let screenFrame = (info[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue,
              let window = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .filter({ $0.activationState == .foregroundActive })
                .flatMap(\.windows)
                .first(where: \.isKeyWindow) else { return }

        let frame = window.convert(screenFrame, from: window.screen.coordinateSpace)
        let overlap = window.bounds.intersection(frame)
        guard !overlap.isNull, overlap.height > 0,
              overlap.width >= window.bounds.width - 1,
              abs(overlap.maxY - window.bounds.maxY) < 1 else { return }

        // Keep the docked height while the keyboard slides out as well.
        channel.invokeMethod("dockedInset", arguments: Double(overlap.height))
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

private final class GlassViewFactory: NSObject, FlutterPlatformViewFactory {
    static let viewType = "dev.heroui/glass_view"
    private let messenger: FlutterBinaryMessenger

    init(messenger: FlutterBinaryMessenger) {
        self.messenger = messenger
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        FlutterStandardMessageCodec.sharedInstance()
    }

    func create(withFrame frame: CGRect, viewIdentifier id: Int64,
                arguments args: Any?) -> FlutterPlatformView {
        GlassPlatformView(frame: frame, id: id, arguments: args, messenger: messenger)
    }
}

private final class GlassPlatformView: NSObject, FlutterPlatformView {
    private let blurView: GlassEffectView
    private let channel: FlutterMethodChannel

    init(frame: CGRect, id: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
        blurView = GlassEffectView(effect: nil)
        blurView.frame = frame
        blurView.isUserInteractionEnabled = false
        blurView.accessibilityElementsHidden = true
        channel = FlutterMethodChannel(name: "\(GlassViewFactory.viewType)/\(id)",
                                       binaryMessenger: messenger)
        super.init()
        blurView.configure(arguments)
        channel.setMethodCallHandler { [weak self] call, result in
            guard call.method == "configure" else {
                result(FlutterMethodNotImplemented)
                return
            }
            self?.blurView.configure(call.arguments)
            result(nil)
        }
    }

    deinit {
        channel.setMethodCallHandler(nil)
    }

    func view() -> UIView { blurView }
}

private final class GlassEffectView: UIVisualEffectView {
    private var tintStyle = UIBlurEffect.Style.light
    private var usesSheetMaterial = false
    private var strength: CGFloat = 0.25
    private var animator: UIViewPropertyAnimator?

    private static let styles: [String: UIBlurEffect.Style] = [
        "extraLight": .extraLight,
        "light": .light,
        "dark": .dark,
        "regular": .regular,
        "prominent": .prominent,
        "systemUltraThinMaterial": .systemUltraThinMaterial,
        "systemThinMaterial": .systemThinMaterial,
        "systemMaterial": .systemMaterial,
        "systemThickMaterial": .systemThickMaterial,
        "systemChromeMaterial": .systemChromeMaterial,
        "systemUltraThinMaterialLight": .systemUltraThinMaterialLight,
        "systemThinMaterialLight": .systemThinMaterialLight,
        "systemMaterialLight": .systemMaterialLight,
        "systemThickMaterialLight": .systemThickMaterialLight,
        "systemChromeMaterialLight": .systemChromeMaterialLight,
        "systemUltraThinMaterialDark": .systemUltraThinMaterialDark,
        "systemThinMaterialDark": .systemThinMaterialDark,
        "systemMaterialDark": .systemMaterialDark,
        "systemThickMaterialDark": .systemThickMaterialDark,
        "systemChromeMaterialDark": .systemChromeMaterialDark,
    ]

    func configure(_ arguments: Any?) {
        guard let options = arguments as? [String: Any] else { return }
        if let intensity = options["intensity"] as? NSNumber {
            strength = CGFloat(min(100, max(1, intensity.doubleValue)) / 100)
        }
        contentView.backgroundColor = (options["foregroundColor"] as? NSNumber).map { value in
            let argb = value.uint32Value
            return UIColor(
                red: CGFloat((argb >> 16) & 0xff) / 255,
                green: CGFloat((argb >> 8) & 0xff) / 255,
                blue: CGFloat(argb & 0xff) / 255,
                alpha: CGFloat((argb >> 24) & 0xff) / 255
            )
        }
        let tint = (options["tint"] as? String).flatMap { Self.styles[$0] } ?? .light
        let sheetMaterial = options["sheetMaterial"] as? Bool ?? false
        if tint != tintStyle || usesSheetMaterial != sheetMaterial {
            tintStyle = tint
            usesSheetMaterial = sheetMaterial
            updateEffect()
        } else {
            animator?.fractionComplete = strength
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateEffect()
    }

    private func updateEffect() {
        animator?.stopAnimation(true)
        animator = nil
        effect = nil
        guard window != nil else { return }
#if compiler(>=6.2)
        if usesSheetMaterial, #available(iOS 26, *) {
            effect = UIGlassEffect(style: .regular)
            return
        }
#endif
        let blur = UIBlurEffect(style: tintStyle)
        if usesSheetMaterial {
            effect = blur
            return
        }
        let blurAnimator = UIViewPropertyAnimator(duration: 1, curve: .linear) { [weak self] in
            self?.effect = blur
        }
        blurAnimator.fractionComplete = strength
        animator = blurAnimator
    }

    deinit {
        animator?.stopAnimation(true)
    }
}

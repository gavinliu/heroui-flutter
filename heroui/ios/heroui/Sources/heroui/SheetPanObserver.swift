import Flutter
import UIKit

/// Shares UIKit's pan translation and release velocity while Flutter owns the gesture.
final class SheetPanObserver: NSObject, UIGestureRecognizerDelegate {
    private weak var registrar: FlutterPluginRegistrar?
    private let channel: FlutterMethodChannel
    private var pan: SheetPanGestureRecognizer?
    private var lastRelease: (contactTime: Int64, velocity: Double)?

    init(registrar: FlutterPluginRegistrar) {
        self.registrar = registrar
        channel = FlutterMethodChannel(name: "dev.heroui/sheet_pan",
                                       binaryMessenger: registrar.messenger())
        super.init()
        channel.setMethodCallHandler { [weak self] call, result in
            guard let self else { return result(FlutterMethodNotImplemented) }
            switch call.method {
            case "setEnabled":
                guard let enabled = call.arguments as? Bool else {
                    return result(FlutterMethodNotImplemented)
                }
                setEnabled(enabled)
                result(nil)
            case "releaseVelocity":
                let contact = (call.arguments as? NSNumber)?.int64Value
                result(lastRelease?.contactTime == contact ? lastRelease?.velocity : nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    private func setEnabled(_ enabled: Bool) {
        let view = enabled ? registrar?.viewController?.viewIfLoaded : nil
        if let pan {
            if let view, pan.view === view { return }
            pan.view?.removeGestureRecognizer(pan)
            self.pan = nil
            lastRelease = nil
        }
        guard let view else { return }
        let pan = SheetPanGestureRecognizer(target: self, action: #selector(observe(_:)))
        pan.delegate = self
        pan.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.direct.rawValue)]
        pan.maximumNumberOfTouches = 1
        pan.cancelsTouchesInView = false
        pan.delaysTouchesBegan = false
        pan.delaysTouchesEnded = false
        view.addGestureRecognizer(pan)
        self.pan = pan
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        true
    }

    @objc private func observe(_ pan: SheetPanGestureRecognizer) {
        guard let view = pan.view, let contactTime = pan.contactTime else { return }
        switch pan.state {
        case .began:
            guard let sampleTime = pan.sampleTime else { return }
            let origin = pan.location(in: view).y - pan.translation(in: view).y
            channel.invokeMethod("start", arguments: [contactTime, sampleTime, Double(origin)] as [Any])
        case .ended:
            lastRelease = (contactTime, Double(pan.velocity(in: view).y))
        default:
            break
        }
    }

    deinit {
        if let pan { pan.view?.removeGestureRecognizer(pan) }
        channel.setMethodCallHandler(nil)
    }
}

private final class SheetPanGestureRecognizer: UIPanGestureRecognizer {
    private(set) var contactTime: Int64?
    private(set) var sampleTime: Int64?

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        if contactTime == nil, let touch = touches.first {
            contactTime = Int64(touch.timestamp * 1_000_000)
        }
        super.touchesBegan(touches, with: event)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        if let touch = touches.first {
            sampleTime = Int64(touch.timestamp * 1_000_000)
        }
        super.touchesMoved(touches, with: event)
    }

    override func reset() {
        super.reset()
        contactTime = nil
        sampleTime = nil
    }
}

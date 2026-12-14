import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  static var supportsModernBackSwipe: Bool {
    #if compiler(>=6.2)
    if #available(iOS 26.0, *) { return true }
    #endif
    return false
  }

  private var previewBackSwipe: PreviewBackSwipeDecision?
  private var launchObservation: NSKeyValueObservation?

  override func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
                      options connectionOptions: UIScene.ConnectionOptions) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    if let window, let host = window.rootViewController as? FlutterViewController {
      installLaunchTransition(on: host, in: window)
    }
    guard Self.supportsModernBackSwipe, let scene = scene as? UIWindowScene else {
      return
    }
    DispatchQueue.main.async { [weak self, weak scene] in
      guard let host = scene?.keyWindow?.rootViewController else { return }
      self?.previewBackSwipe = PreviewBackSwipeDecision(host: host)
    }
  }

  func backSwipeDecision(startedAt: Int64, rightToLeft: Bool) -> Bool? {
    previewBackSwipe?.decision(startedAt: startedAt, rightToLeft: rightToLeft)
  }

  private func installLaunchTransition(on host: FlutterViewController, in window: UIWindow) {
    host.loadViewIfNeeded()
    guard !host.isDisplayingFlutterUI,
          let splash = UIStoryboard(name: "LaunchScreen", bundle: nil)
            .instantiateInitialViewController()?.view else { return }

    host.splashScreenView = nil
    splash.frame = window.bounds
    splash.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    splash.isUserInteractionEnabled = false
    splash.accessibilityElementsHidden = true
    // UIKit can attach the root view after willConnect returns.
    splash.layer.zPosition = 1
    window.addSubview(splash)

    launchObservation = host.observe(\.isDisplayingFlutterUI, options: .new) {
      [weak self, weak splash] _, change in
      guard change.newValue == true, let splash else { return }
      self?.launchObservation = nil
      if UIAccessibility.isReduceMotionEnabled {
        splash.removeFromSuperview()
      } else {
        UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseInOut, .allowUserInteraction]) {
          splash.alpha = 0
        } completion: { _ in
          splash.removeFromSuperview()
        }
      }
    }
  }
}

/// Observes the system edge gesture on the same view that receives Flutter touches.
private final class PreviewBackSwipeDecision: NSObject, UINavigationControllerDelegate,
                                            UIGestureRecognizerDelegate {
  private let navigation = UINavigationController()
  private let root = UIViewController()
  private let top = UIViewController()
  private var touchStartedAt: Int64?
  private var transitionInProgress = false
  private var lastDecision: (startedAt: Int64, pop: Bool)?

  init(host: UIViewController) {
    super.init()
    navigation.delegate = self
    navigation.setViewControllers([root, top], animated: false)
    navigation.setNavigationBarHidden(true, animated: false)

    // The controllers provide UIKit's interactive transition without painting a second stack.
    host.addChild(navigation)
    navigation.view.frame = host.view.bounds
    navigation.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    navigation.view.layer.opacity = 0
    navigation.view.isUserInteractionEnabled = false
    navigation.view.accessibilityElementsHidden = true
    host.view.insertSubview(navigation.view, at: 0)
    navigation.didMove(toParent: host)

    #if compiler(>=6.2)
    if #available(iOS 26.0, *) {
      navigation.interactiveContentPopGestureRecognizer?.isEnabled = false
    }
    #endif
    guard let edge = navigation.interactivePopGestureRecognizer else { return }
    edge.delegate = self
    edge.cancelsTouchesInView = false
    edge.delaysTouchesBegan = false
    edge.delaysTouchesEnded = false
    host.view.addGestureRecognizer(edge)
  }

  func decision(startedAt: Int64, rightToLeft: Bool) -> Bool? {
    let systemRightToLeft = navigation.view.effectiveUserInterfaceLayoutDirection == .rightToLeft
    guard systemRightToLeft == rightToLeft, lastDecision?.startedAt == startedAt else { return nil }
    return lastDecision?.pop
  }

  func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
    guard touch.type == .direct, !transitionInProgress else { return false }
    touchStartedAt = Int64(touch.timestamp * 1_000_000)
    return true
  }

  func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
    navigation.viewControllers.count == 2 && !transitionInProgress
  }

  func gestureRecognizer(_ recognizer: UIGestureRecognizer,
                         shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
    true
  }

  func navigationController(_ controller: UINavigationController,
                            willShow viewController: UIViewController, animated: Bool) {
    guard viewController === root, animated, let startedAt = touchStartedAt,
      let transition = controller.transitionCoordinator, transition.isInteractive else { return }
    transitionInProgress = true
    transition.notifyWhenInteractionChanges { [weak self] context in
      self?.lastDecision = (startedAt, !context.isCancelled)
    }
    transition.animate(alongsideTransition: nil) { [weak self] context in
      guard let self else { return }
      self.transitionInProgress = false
      if !context.isCancelled {
        self.navigation.setViewControllers([self.root, self.top], animated: false)
      }
    }
  }
}

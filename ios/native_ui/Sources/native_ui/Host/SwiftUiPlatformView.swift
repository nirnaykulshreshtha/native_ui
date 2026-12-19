import Flutter
import SwiftUI
import UIKit

@MainActor
final class SwiftUiPlatformViewFactory: NSObject, FlutterPlatformViewFactory {
  private let registry: NativeViewRegistry
  private weak var hostViewController: UIViewController?

  init(registry: NativeViewRegistry, hostViewController: UIViewController?) {
    self.registry = registry
    self.hostViewController = hostViewController
    super.init()
  }

  nonisolated func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  nonisolated func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    let params = args as? [String: Any]
    let logicalViewId = (params?["viewId"] as? String).flatMap {
      $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0
    } ?? "unknown_view_\(viewId)"

    return MainActor.assumeIsolated {
      SwiftUiPlatformView(
        frame: frame,
        logicalViewId: logicalViewId,
        registry: self.registry,
        hostViewController: self.hostViewController
      )
    }
  }
}

@MainActor
private final class NativeContainerView: UIView {
  weak var hostingController: UIViewController?
  private weak var explicitHost: UIViewController?
  private var lastLayoutSize: CGSize = .zero
  var onBoundsChanged: (() -> Void)?

  init(frame: CGRect, explicitHost: UIViewController?) {
    self.explicitHost = explicitHost
    super.init(frame: frame)
    backgroundColor = .clear
    isOpaque = false
    clipsToBounds = false
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func didMoveToWindow() {
    super.didMoveToWindow()
    attachToHostControllerIfNeeded()
    if bounds.size != .zero && lastLayoutSize == .zero {
      lastLayoutSize = bounds.size
      onBoundsChanged?()
    }
  }

  override func didMoveToSuperview() {
    super.didMoveToSuperview()
    attachToHostControllerIfNeeded()
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    guard let controller = hostingController else { return }
    let targetBounds = bounds
    if controller.view.frame != targetBounds {
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      UIView.performWithoutAnimation {
        controller.view.frame = targetBounds
      }
      CATransaction.commit()
    }
    if abs(lastLayoutSize.width - targetBounds.width) >= 0.5 ||
      abs(lastLayoutSize.height - targetBounds.height) >= 0.5
    {
      lastLayoutSize = targetBounds.size
      onBoundsChanged?()
    }
  }

  func attachToHostControllerIfNeeded() {
    guard let controller = hostingController else { return }
    // Flutter takes a view off screen while it is scrolled away. Keep it as it
    // is, so it can return without being set up again.
    if window == nil, controller.view.superview === self { return }
    let targetHost = findNearestViewController() ?? explicitHost ?? window?.rootViewController

    CATransaction.begin()
    CATransaction.setDisableActions(true)
    UIView.performWithoutAnimation {
      if controller.view.superview !== self {
        controller.view.frame = bounds
        controller.view.translatesAutoresizingMaskIntoConstraints = true
        controller.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        if let host = targetHost, controller.parent !== host {
          detachFromParent(controller)
          host.addChild(controller)
          addSubview(controller.view)
          controller.didMove(toParent: host)
        } else {
          addSubview(controller.view)
        }
      } else if let host = targetHost, controller.parent !== host {
        detachFromParent(controller)
        host.addChild(controller)
        controller.didMove(toParent: host)
      }
    }
    CATransaction.commit()
  }

  private func detachFromParent(_ controller: UIViewController) {
    guard controller.parent != nil else { return }
    controller.willMove(toParent: nil)
    controller.removeFromParent()
  }

  private func findNearestViewController() -> UIViewController? {
    var responder: UIResponder? = self
    while let current = responder {
      if let viewController = current as? UIViewController {
        return viewController
      }
      responder = current.next
    }
    return nil
  }
}

@MainActor
final class SwiftUiPlatformView: NSObject, FlutterPlatformView {
  private let logicalViewId: String
  private let registry: NativeViewRegistry
  private let viewState: NativeViewState
  private let containerView: NativeContainerView
  private let hostingController: UIHostingController<NativeRootView>
  private var measureScheduled = false

  init(
    frame: CGRect,
    logicalViewId: String,
    registry: NativeViewRegistry,
    hostViewController: UIViewController?
  ) {
    self.logicalViewId = logicalViewId
    self.registry = registry
    let state = registry.getOrCreate(viewId: logicalViewId)
    self.viewState = state

    let container = NativeContainerView(frame: frame, explicitHost: hostViewController)
    self.containerView = container

    let rootView = NativeRootView(viewState: state)
    let controller = UIHostingController(rootView: rootView)
    controller.view.backgroundColor = .clear
    controller.view.isOpaque = false
    controller.view.clipsToBounds = false
    controller.view.frame = container.bounds
    controller.view.translatesAutoresizingMaskIntoConstraints = true
    controller.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    // Flutter owns safe-area layout and passes the insets bars need explicitly.
    if #available(iOS 16.4, *) {
      controller.safeAreaRegions = []
    }
    self.hostingController = controller
    container.hostingController = controller

    super.init()

    state.onMeasureRequested = { [weak self] in
      self?.scheduleMeasurement()
    }
    container.onBoundsChanged = { [weak self] in
      self?.scheduleMeasurement()
    }

    container.attachToHostControllerIfNeeded()
    scheduleMeasurement()
  }

  nonisolated func view() -> UIView {
    MainActor.assumeIsolated {
      containerView
    }
  }

  private func scheduleMeasurement() {
    guard !viewState.disposed, !measureScheduled else { return }
    measureScheduled = true
    Task { @MainActor [weak self] in
      guard let self else { return }
      self.measureScheduled = false
      self.measureAndReport()
    }
  }

  private func measureAndReport() {
    guard !viewState.disposed, let config = viewState.config else { return }
    let desiredStyle: UIUserInterfaceStyle = switch config.theme.brightnessOverride {
    case .light: .light
    case .dark: .dark
    case .system: .unspecified
    }
    if hostingController.overrideUserInterfaceStyle != desiredStyle {
      UIView.performWithoutAnimation {
        hostingController.overrideUserInterfaceStyle = desiredStyle
      }
    }
    let maxW = viewState.constraintMaxWidth.map { CGFloat($0) } ?? CGFloat.greatestFiniteMagnitude
    let maxH = viewState.constraintMaxHeight.map { CGFloat($0) } ?? CGFloat.greatestFiniteMagnitude
    let targetSize = CGSize(width: maxW, height: maxH)
    var measured = hostingController.sizeThatFits(in: targetSize)
    // A view that fills an unbounded axis has no natural size on it.
    let unbounded: CGFloat = 100_000
    if measured.width > unbounded { measured.width = containerView.bounds.width }
    if measured.height > unbounded { measured.height = containerView.bounds.height }
    if measured.width.isFinite, measured.height.isFinite,
      measured.width > 0, measured.height > 0
    {
      viewState.reportMeasuredSize(
        width: Double(measured.width),
        height: Double(measured.height)
      )
    }
  }

  deinit {
    let controller = hostingController
    let targetViewId = logicalViewId
    let targetRegistry = registry
    let targetState = viewState
    Task { @MainActor in
      targetState.onMeasureRequested = nil
      controller.willMove(toParent: nil)
      controller.view.removeFromSuperview()
      controller.removeFromParent()
      targetRegistry.disposeView(viewId: targetViewId)
    }
  }
}

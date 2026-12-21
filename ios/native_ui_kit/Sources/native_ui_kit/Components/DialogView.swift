import SwiftUI
import UIKit

/// Presents a UIKit alert, action sheet, or menu while the view exists.
struct NativeDialogView: UIViewRepresentable {
  let props: WireDialogProps
  let theme: WireThemeContext
  let onSelect: @MainActor (Int) -> Void

  func makeUIView(context: Context) -> PresenterView { PresenterView() }

  func updateUIView(_ view: PresenterView, context: Context) {
    view.applyNativeTheme(theme)
    view.props = props
    view.onSelect = onSelect
    view.presentIfNeeded()
  }

  static func dismantleUIView(_ view: PresenterView, coordinator: ()) { view.tearDown() }

  @MainActor
  final class PresenterView: UIView {
    var props: WireDialogProps?
    var onSelect: (@MainActor (Int) -> Void)?
    private weak var alert: UIAlertController?
    private var presented = false
    private var answered = false

    override func didMoveToWindow() {
      super.didMoveToWindow()
      presentIfNeeded()
    }

    func presentIfNeeded() {
      guard window != nil, !presented, props != nil else { return }
      presented = true
      // Let Flutter finish laying the view out, so anchors are right.
      DispatchQueue.main.async { [weak self] in self?.present() }
    }

    func tearDown() {
      answered = true
      alert?.dismiss(animated: true)
    }

    private func answer(_ index: Int) {
      guard !answered else { return }
      answered = true
      onSelect?(index)
    }

    private func present() {
      guard let props, let window, !answered else { return }
      if props.kind == .menu, #available(iOS 17.4, *) {
        presentMenu(props)
        return
      }
      guard var top = window.rootViewController else { return }
      while let next = top.presentedViewController, !next.isBeingDismissed { top = next }

      let alert = UIAlertController(
        title: props.title, message: props.message,
        preferredStyle: props.kind == .alert ? .alert : .actionSheet)
      for (index, item) in props.actions.enumerated() {
        let style: UIAlertAction.Style =
          item.isCancel ? .cancel : item.destructive ? .destructive : .default
        let action = UIAlertAction(title: item.title, style: style) { [weak self] _ in
          self?.answer(index)
        }
        action.isEnabled = item.enabled
        alert.addAction(action)
      }
      if props.kind != .alert, !props.actions.contains(where: \.isCancel) {
        alert.addAction(
          UIAlertAction(title: systemString("Cancel"), style: .cancel) { [weak self] _ in
            self?.answer(-1)
          })
      }
      alert.view.tintColor = tintColor
      // The alert is outside this view, so it needs the theme's settings itself.
      alert.overrideUserInterfaceStyle = traitCollection.userInterfaceStyle
      if #available(iOS 17.0, *) {
        alert.traitOverrides.preferredContentSizeCategory =
          traitCollection.preferredContentSizeCategory
      }
      if let popover = alert.popoverPresentationController {
        popover.sourceView = self
        popover.sourceRect = CGRect(origin: anchor(props), size: .zero)
        popover.permittedArrowDirections = props.anchorX == nil ? [] : .any
      }
      self.alert = alert
      top.present(alert, animated: true)
    }

    private func anchor(_ props: WireDialogProps) -> CGPoint {
      CGPoint(
        x: props.anchorX.map { CGFloat($0) } ?? bounds.midX,
        y: props.anchorY.map { CGFloat($0) } ?? bounds.midY)
    }

    @available(iOS 17.4, *)
    private func presentMenu(_ props: WireDialogProps) {
      let button = MenuAnchorButton(frame: CGRect(origin: anchor(props), size: CGSize(width: 1, height: 1)))
      button.onEnd = { [weak self] in self?.answer(-1) }
      var sections: [[UIMenuElement]] = [[]]
      for (index, item) in props.actions.enumerated() {
        if item.dividerBefore { sections.append([]) }
        var attributes: UIMenuElement.Attributes = []
        if item.destructive { attributes.insert(.destructive) }
        if !item.enabled { attributes.insert(.disabled) }
        sections[sections.count - 1].append(
          UIAction(
            title: item.title, subtitle: item.subtitle, image: symbolImage(item.icon),
            attributes: attributes, state: item.checked ? .on : .off
          ) { [weak self] _ in self?.answer(index) })
      }
      button.menu = UIMenu(children: sections.map { UIMenu(options: .displayInline, children: $0) })
      button.showsMenuAsPrimaryAction = true
      addSubview(button)
      button.performPrimaryAction()
    }
  }

  final class MenuAnchorButton: UIButton {
    var onEnd: (@MainActor () -> Void)?

    override func contextMenuInteraction(
      _ interaction: UIContextMenuInteraction,
      willEndFor configuration: UIContextMenuConfiguration,
      animator: (any UIContextMenuInteractionAnimating)?
    ) {
      super.contextMenuInteraction(interaction, willEndFor: configuration, animator: animator)
      // The chosen action runs first, so this only reports a dismissal.
      if let animator {
        animator.addCompletion { [weak self] in self?.onEnd?() }
      } else {
        onEnd?()
      }
    }
  }
}

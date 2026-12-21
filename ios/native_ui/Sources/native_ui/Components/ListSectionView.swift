import SwiftUI
import UIKit

/// A `UITableView` that is as tall as its content and never scrolls.
@MainActor
final class SelfSizingTableView: UITableView {
  /// Called when the content changes height outside a measurement, for example
  /// after a text size change.
  var onHeightChanged: (() -> Void)?
  private var measuring = false

  /// Flutter places this view and already keeps it clear of the system bars.
  /// UIKit would still inset a table that scrolls under one, which changes its
  /// height and moves its rows on every frame.
  override var safeAreaInsets: UIEdgeInsets { .zero }

  override var contentSize: CGSize {
    didSet {
      guard abs(oldValue.height - contentSize.height) >= 0.5 else { return }
      invalidateIntrinsicContentSize()
      if !measuring { onHeightChanged?() }
    }
  }

  override var intrinsicContentSize: CGSize {
    CGSize(width: UIView.noIntrinsicMetric, height: contentSize.height)
  }

  func fittingHeight(width: CGFloat) -> CGFloat {
    measuring = true
    defer { measuring = false }
    if abs(bounds.width - width) > 0.5 {
      frame.size = CGSize(width: width, height: max(bounds.height, 1))
    }
    layoutIfNeeded()
    // Rows outside the bounds only have an estimated height, so grow until
    // every row has been laid out.
    for _ in 0..<8 where contentSize.height - bounds.height > 0.5 {
      frame.size.height = contentSize.height
      layoutIfNeeded()
    }
    return contentSize.height
  }
}

struct NativeListSectionView: UIViewRepresentable {
  let props: WireListSectionProps
  let theme: WireThemeContext
  let onPress: @MainActor (Int) -> Void
  let onToggle: @MainActor (Int, Bool) -> Void
  let onHeightChanged: @MainActor () -> Void

  @MainActor
  final class Coordinator: NSObject, UITableViewDataSource, UITableViewDelegate {
    var parent: NativeListSectionView

    init(_ parent: NativeListSectionView) { self.parent = parent }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
      parent.props.rows.count
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
      supplementary(tableView, "header", parent.props.header)
    }

    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
      supplementary(tableView, "footer", parent.props.footer)
    }

    /// Unlike the table's own titles, these follow the theme's text size.
    private func supplementary(_ table: UITableView, _ id: String, _ text: String?) -> UIView? {
      guard let text,
        let view = table.dequeueReusableHeaderFooterView(withIdentifier: id)
      else { return nil }
      var content =
        id == "header"
        ? (parent.props.inset
          ? UIListContentConfiguration.groupedHeader() : .plainHeader())
        : (parent.props.inset ? .groupedFooter() : .plainFooter())
      if #available(iOS 26.0, *) {
        content = id == "header" ? .header() : .footer()
      }
      content.text = text
      view.contentConfiguration = content
      return view
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
      parent.props.header == nil ? .leastNormalMagnitude : UITableView.automaticDimension
    }

    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
      parent.props.footer == nil ? .leastNormalMagnitude : UITableView.automaticDimension
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
      let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
      configure(cell, at: indexPath.row)
      return cell
    }

    func configure(_ cell: UITableViewCell, at index: Int) {
      let row = parent.props.rows[index]
      var content =
        row.trailingText == nil
        ? UIListContentConfiguration.subtitleCell() : UIListContentConfiguration.valueCell()
      content.text = row.title
      content.secondaryText = row.trailingText ?? row.subtitle
      if row.trailingText != nil, let subtitle = row.subtitle {
        content.text = "\(row.title)\n\(subtitle)"
      }
      content.image = symbolImage(row.icon)
      content.imageProperties.tintColor = row.iconColorArgb.map { UIColor(colorFromArgb($0)) }
      if row.destructive {
        content.textProperties.color = .systemRed
        content.imageProperties.tintColor = .systemRed
      }
      if !row.enabled { content.textProperties.color = .tertiaryLabel }
      cell.contentConfiguration = content
      cell.selectionStyle = row.tappable && row.enabled ? .default : .none
      cell.accessibilityTraits = row.tappable ? .button : []
      if !row.enabled { cell.accessibilityTraits.insert(.notEnabled) }

      cell.accessoryType =
        switch row.accessory {
        case .disclosure: .disclosureIndicator
        case .checkmark: row.value ? .checkmark : .none
        case .none, .toggle: .none
        }
      if row.accessory == .toggle {
        let toggle = cell.accessoryView as? UISwitch ?? makeSwitch()
        toggle.tag = index
        toggle.isEnabled = row.enabled
        toggle.accessibilityLabel = row.title
        if toggle.isOn != row.value { toggle.setOn(row.value, animated: cell.window != nil) }
        cell.accessoryView = toggle
      } else {
        cell.accessoryView = nil
      }
    }

    private func makeSwitch() -> UISwitch {
      let toggle = UISwitch()
      toggle.addTarget(self, action: #selector(toggled(_:)), for: .valueChanged)
      return toggle
    }

    @objc private func toggled(_ sender: UISwitch) {
      parent.onToggle(sender.tag, sender.isOn)
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
      let row = parent.props.rows[indexPath.row]
      return row.tappable && row.enabled
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
      tableView.deselectRow(at: indexPath, animated: true)
      parent.onPress(indexPath.row)
    }
  }

  func makeCoordinator() -> Coordinator { Coordinator(self) }

  func makeUIView(context: Context) -> SelfSizingTableView {
    let table = SelfSizingTableView(frame: .zero, style: props.inset ? .insetGrouped : .plain)
    table.register(UITableViewCell.self, forCellReuseIdentifier: "row")
    for id in ["header", "footer"] {
      table.register(UITableViewHeaderFooterView.self, forHeaderFooterViewReuseIdentifier: id)
    }
    table.dataSource = context.coordinator
    table.delegate = context.coordinator
    table.isScrollEnabled = false
    table.backgroundColor = .clear
    table.sectionHeaderTopPadding = 0
    // Without these, a grouped table adds large blank margins above and below.
    let hairline = CGRect(x: 0, y: 0, width: 0, height: CGFloat.leastNormalMagnitude)
    table.tableHeaderView = UIView(frame: hairline)
    table.tableFooterView = UIView(frame: hairline)
    table.contentInsetAdjustmentBehavior = .never
    table.insetsLayoutMarginsFromSafeArea = false
    table.insetsContentViewsToSafeArea = false
    table.rowHeight = UITableView.automaticDimension
    table.estimatedRowHeight = 52
    return table
  }

  func updateUIView(_ table: SelfSizingTableView, context: Context) {
    table.applyNativeTheme(theme)
    table.onHeightChanged = onHeightChanged
    let old = context.coordinator.parent
    context.coordinator.parent = self
    guard old.props != props else { return }
    var sameLayout = props
    if old.props.rows.count == props.rows.count {
      for index in sameLayout.rows.indices { sameLayout.rows[index].value = old.props.rows[index].value }
    }
    if sameLayout == old.props {
      // Only values changed: keep the cells so switches can animate.
      for case let path in table.indexPathsForVisibleRows ?? [] {
        table.cellForRow(at: path).map { context.coordinator.configure($0, at: path.row) }
      }
    } else {
      table.reloadData()
    }
  }

  @available(iOS 16.0, *)
  func sizeThatFits(
    _ proposal: ProposedViewSize, uiView: SelfSizingTableView, context: Context
  ) -> CGSize? {
    guard let width = proposal.width, width.isFinite, width > 0, width < 100_000 else { return nil }
    return CGSize(width: width, height: uiView.fittingHeight(width: width))
  }
}

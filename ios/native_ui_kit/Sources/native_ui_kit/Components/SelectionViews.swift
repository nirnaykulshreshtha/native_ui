import SwiftUI

// MARK: - Toggles

struct NativeToggleView: View {
  let props: WireToggleProps
  let onChange: @MainActor (Bool?) -> Void

  var body: some View {
    let tint = props.tintArgb.map(colorFromArgb)
    switch props.kind {
    case .toggle:
      Toggle("", isOn: binding).labelsHidden().tint(tint)
    case .button:
      Toggle(isOn: binding) {
        HStack(spacing: 6) {
          if let icon = props.icon { Image(systemName: sfSymbolName(for: icon)) }
          Text(props.label ?? "")
        }
        .padding(.vertical, 6)
      }
      .toggleStyle(.button)
      .tint(tint)
      .frame(minHeight: 44)
    case .checkbox:
      Button {
        onChange(nextValue)
      } label: {
        HStack(spacing: 10) {
          Image(systemName: symbol)
            .font(.title2)
            .foregroundStyle(props.value == false ? Color.secondary : tint ?? Color.accentColor)
            .modifier(SymbolReplaceModifier())
          if let label = props.label { Text(label).foregroundStyle(.primary) }
        }
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityAddTraits(props.value == true ? [.isSelected] : [])
    }
  }

  private var binding: Binding<Bool> {
    Binding(get: { props.value ?? false }, set: { onChange($0) })
  }

  /// Unchecked, checked, then mixed for three-state boxes.
  private var nextValue: Bool? {
    switch props.value {
    case false: true
    case true: props.tristate ? nil : false
    default: false
    }
  }

  private var symbol: String {
    switch props.value {
    case true: "checkmark.square.fill"
    case false: "square"
    default: "minus.square.fill"
    }
  }
}

struct SymbolReplaceModifier: ViewModifier {
  func body(content: Content) -> some View {
    if #available(iOS 17.0, *) {
      content.contentTransition(.symbolEffect(.replace))
    } else {
      content
    }
  }
}

struct NativeChipView: View {
  let props: WireChipProps
  let onPress: @MainActor (Int) -> Void

  var body: some View {
    let tint = props.tintArgb.map(colorFromArgb) ?? .accentColor
    HStack(spacing: 6) {
      Button { onPress(0) } label: {
        HStack(spacing: 6) {
          if props.kind == .filter && props.selected {
            Image(systemName: "checkmark").font(.footnote.bold())
          } else if let icon = props.icon {
            Image(systemName: sfSymbolName(for: icon)).font(.footnote)
          }
          Text(props.label).font(.subheadline).lineLimit(1)
        }
        .frame(minHeight: 34)
        .contentShape(Rectangle())
      }
      .accessibilityAddTraits(props.selected ? .isSelected : [])
      if props.removable {
        Button { onPress(-1) } label: {
          Image(systemName: "xmark").font(.caption2.bold())
            .frame(minWidth: 24, minHeight: 34)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("\(systemString("Delete")) \(props.label)")
      }
    }
    .buttonStyle(.plain)
    .foregroundStyle(props.selected ? AnyShapeStyle(tint) : AnyShapeStyle(.primary))
    .padding(.horizontal, 12)
    .background(
      props.selected ? tint.opacity(0.18) : Color(uiColor: .secondarySystemFill), in: Capsule()
    )
    .overlay(Capsule().strokeBorder(props.selected ? tint.opacity(0.5) : .clear))
    .frame(minHeight: 44)
  }
}

/// A word UIKit already ships translated.
func systemString(_ key: String) -> String {
  Bundle(for: UIApplication.self).localizedString(forKey: key, value: key, table: nil)
}

// MARK: - Sliders

struct NativeSliderView: View {
  let props: WireSliderProps
  let onChange: @MainActor (WireChangePhase, Double, Double?) -> Void

  var body: some View {
    Group {
      if let end = props.end {
        RangeSlider(props: props, end: end, onChange: onChange)
      } else {
        let value = Binding(get: { props.start }, set: { onChange(.change, $0, nil) })
        let editing: (Bool) -> Void = { onChange($0 ? .start : .end, props.start, nil) }
        if props.steps > 0 {
          Slider(
            value: value, in: props.min...props.max,
            step: (props.max - props.min) / Double(props.steps),
            label: { EmptyView() },
            minimumValueLabel: { icon(props.minIcon) },
            maximumValueLabel: { icon(props.maxIcon) },
            onEditingChanged: editing)
        } else {
          Slider(
            value: value, in: props.min...props.max,
            label: { EmptyView() },
            minimumValueLabel: { icon(props.minIcon) },
            maximumValueLabel: { icon(props.maxIcon) },
            onEditingChanged: editing)
        }
      }
    }
    .tint(props.tintArgb.map(colorFromArgb))
    .frame(minHeight: 44)
  }

  @ViewBuilder
  private func icon(_ token: WireIconToken?) -> some View {
    if let token {
      Image(systemName: sfSymbolName(for: token)).foregroundStyle(.secondary)
    }
  }
}

/// iOS has no range slider, so this one is built from SwiftUI shapes.
private struct RangeSlider: View {
  let props: WireSliderProps
  let end: Double
  let onChange: @MainActor (WireChangePhase, Double, Double?) -> Void

  @State private var dragsEnd: Bool?
  private let thumb: CGFloat = 28

  var body: some View {
    GeometryReader { geometry in
      let track = max(1, geometry.size.width - thumb)
      let startX = position(props.start) * track
      let endX = position(end) * track
      ZStack(alignment: .leading) {
        Capsule().fill(Color(uiColor: .systemFill)).frame(height: 6)
        Capsule().fill(.tint)
          .frame(width: max(0, endX - startX), height: 6)
          .offset(x: startX + thumb / 2)
        thumbView(value: props.start, isEnd: false).offset(x: startX)
        thumbView(value: end, isEnd: true).offset(x: endX)
      }
      .frame(maxHeight: .infinity)
      .contentShape(Rectangle())
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged { drag in
            let x = drag.location.x - thumb / 2
            if dragsEnd == nil {
              let toStart = abs(x - startX)
              let toEnd = abs(x - endX)
              dragsEnd = toStart == toEnd ? x > endX : toEnd < toStart
              onChange(.start, props.start, end)
            }
            move(isEnd: dragsEnd == true, to: snapped(props.min + Double(x / track) * span))
          }
          .onEnded { _ in
            dragsEnd = nil
            onChange(.end, props.start, end)
          }
      )
    }
    .frame(height: 44)
  }

  private var span: Double { props.max - props.min }
  private var step: Double { props.steps > 0 ? span / Double(props.steps) : span / 20 }

  private func position(_ value: Double) -> CGFloat { CGFloat((value - props.min) / span) }

  private func snapped(_ value: Double) -> Double {
    guard props.steps > 0 else { return value }
    return props.min + ((value - props.min) / step).rounded() * step
  }

  private func move(isEnd: Bool, to value: Double) {
    if isEnd {
      onChange(.change, props.start, min(max(value, props.start), props.max))
    } else {
      onChange(.change, max(min(value, end), props.min), end)
    }
  }

  private func thumbView(value: Double, isEnd: Bool) -> some View {
    Circle().fill(.white)
      .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
      .frame(width: thumb, height: thumb)
      .accessibilityElement()
      .accessibilityValue(value.formatted(.number.precision(.fractionLength(0...2))))
      .accessibilityAdjustableAction { direction in
        onChange(.start, props.start, end)
        move(isEnd: isEnd, to: value + (direction == .increment ? step : -step))
        onChange(.end, props.start, end)
      }
  }
}

struct NativeStepperView: View {
  let props: WireStepperProps
  let onChange: @MainActor (Double) -> Void

  var body: some View {
    HStack(spacing: 12) {
      if let label = props.label {
        Text(label)
        Spacer(minLength: 0)
      }
      Text(props.valueText).foregroundStyle(.secondary).monospacedDigit()
      Stepper(
        props.label ?? "",
        onIncrement: props.value < props.max
          ? { onChange(min(props.max, props.value + props.step)) } : nil,
        onDecrement: props.value > props.min
          ? { onChange(max(props.min, props.value - props.step)) } : nil
      )
      .labelsHidden()
      .accessibilityValue(props.valueText)
    }
    .frame(minHeight: 44)
  }
}

// MARK: - Pickers

struct NativePickerView: View {
  let props: WirePickerProps
  let onSelect: @MainActor (Int) -> Void

  var body: some View {
    let selection = Binding(get: { Int(props.selectedIndex) }, set: { onSelect($0) })
    switch props.kind {
    case .segmented:
      picker(selection).pickerStyle(.segmented).labelsHidden().frame(minHeight: 44)
    case .wheel:
      picker(selection).pickerStyle(.wheel).labelsHidden().frame(height: 200).clipped()
    case .menu:
      HStack {
        if let label = props.label {
          Text(label)
          Spacer(minLength: 8)
        }
        Menu {
          picker(selection)
        } label: {
          HStack(spacing: 4) {
            Text(current ?? "–").lineLimit(1)
            Image(systemName: "chevron.up.chevron.down").font(.footnote)
          }
          .frame(minHeight: 44)
        }
      }
    case .radio:
      VStack(alignment: .leading, spacing: 0) {
        if let label = props.label {
          Text(label).font(.subheadline).foregroundStyle(.secondary).padding(.bottom, 4)
        }
        ForEach(Array(props.options.enumerated()), id: \.offset) { index, option in
          let selected = index == Int(props.selectedIndex)
          Button { onSelect(index) } label: {
            HStack(spacing: 12) {
              Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                .font(.title3)
                .foregroundStyle(selected ? Color.accentColor : .secondary)
                .modifier(SymbolReplaceModifier())
              if let icon = option.icon { Image(systemName: sfSymbolName(for: icon)) }
              Text(option.label ?? "")
              Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .disabled(!option.enabled)
          .opacity(option.enabled ? 1 : 0.4)
          .accessibilityAddTraits(selected ? .isSelected : [])
        }
      }
    }
  }

  private var current: String? {
    let index = Int(props.selectedIndex)
    return props.options.indices.contains(index) ? props.options[index].label : nil
  }

  private func picker(_ selection: Binding<Int>) -> some View {
    Picker(props.label ?? "", selection: selection) {
      ForEach(Array(props.options.enumerated()), id: \.offset) { index, option in
        if let icon = option.icon, props.kind != .segmented {
          Label(option.label ?? "", systemImage: sfSymbolName(for: icon)).tag(index)
        } else {
          Text(option.label ?? "").tag(index)
        }
      }
    }
  }
}

struct NativeDateView: View {
  let props: WireDateProps
  let onChange: @MainActor (Int64?, Int64?) -> Void

  private static let utc = TimeZone(secondsFromGMT: 0)!

  var body: some View {
    var calendar = Calendar.current
    // Values are wall-clock times in UTC, so the picker must not shift them.
    calendar.timeZone = Self.utc
    return content
      .environment(\.calendar, calendar)
      .environment(\.timeZone, Self.utc)
  }

  @ViewBuilder
  private var content: some View {
    if props.kind == .range {
      // One date above the other, like a start and end row: the system date
      // button lines up with the trailing edge and reserves space before it.
      HStack(spacing: 8) {
        if let label = props.label {
          Text(label)
          Spacer(minLength: 8)
        }
        VStack(alignment: .trailing, spacing: 0) {
          picker("", start, in: date(props.minMs)...(props.endMs.map(date) ?? date(props.maxMs))) {
            onChange(millis($0), props.endMs ?? millis($0))
          }
          picker("", props.endMs.map(date) ?? start, in: start...date(props.maxMs)) {
            onChange(props.startMs ?? millis(start), millis($0))
          }
        }
        .labelsHidden()
        .accessibilityLabel(props.label ?? "")
      }
    } else if props.label == nil || props.display != .compact {
      picker(props.label ?? "", start, in: date(props.minMs)...date(props.maxMs)) {
        onChange(millis($0), nil)
      }
      .labelsHidden()
    } else {
      picker(props.label ?? "", start, in: date(props.minMs)...date(props.maxMs)) {
        onChange(millis($0), nil)
      }
    }
  }

  private var start: Date {
    let today = Calendar.current.dateComponents([.year, .month, .day], from: Date())
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = Self.utc
    let value = props.startMs.map(date) ?? calendar.date(from: today) ?? Date()
    return min(max(value, date(props.minMs)), date(props.maxMs))
  }

  private var components: DatePickerComponents {
    switch props.kind {
    case .time: .hourAndMinute
    case .dateTime: [.date, .hourAndMinute]
    case .date, .range: .date
    }
  }

  private func date(_ ms: Int64) -> Date { Date(timeIntervalSince1970: Double(ms) / 1000) }
  private func millis(_ date: Date) -> Int64 { Int64((date.timeIntervalSince1970 * 1000).rounded()) }

  @ViewBuilder
  private func picker(
    _ label: String, _ value: Date, in range: ClosedRange<Date>,
    set: @escaping @MainActor (Date) -> Void
  ) -> some View {
    let picker = DatePicker(
      label, selection: Binding(get: { value }, set: { set($0) }), in: range,
      displayedComponents: components)
    switch props.kind == .range ? .compact : props.display {
    case .compact: picker.datePickerStyle(.compact).frame(minHeight: 44)
    case .wheel: picker.datePickerStyle(.wheel)
    case .inline:
      // A clock has no graphical form; the wheel is its full-size picker.
      if props.kind == .time {
        picker.datePickerStyle(.wheel)
      } else {
        picker.datePickerStyle(.graphical)
      }
    }
  }
}

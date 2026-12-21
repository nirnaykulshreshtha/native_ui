import SwiftUI

struct NativeProgressView: View {
  let props: WireProgressProps

  var body: some View {
    let tint = props.colorArgb.map(colorFromArgb)
    switch props.kind {
    case .linear:
      Group {
        if let value = props.value {
          ProgressView(value: value)
        } else {
          IndeterminateBar(track: props.trackArgb.map(colorFromArgb))
        }
      }
      .tint(tint)
      .frame(minHeight: 8)
    case .circular:
      if let value = props.value {
        ZStack {
          Circle().stroke(
            props.trackArgb.map(colorFromArgb) ?? Color(uiColor: .systemFill), lineWidth: 5)
          Circle().trim(from: 0, to: value)
            .stroke(.tint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
            .rotationEffect(.degrees(-90))
        }
        .padding(3)
        .frame(width: 44, height: 44)
        .tint(tint)
        .accessibilityElement()
        .accessibilityValue(value.formatted(.percent.precision(.fractionLength(0))))
      } else {
        spinner(tint).frame(width: 44, height: 44)
      }
    case .loading:
      spinner(tint).frame(width: size, height: size)
    case .containedLoading:
      spinner(tint)
        .scaleEffect(0.75)
        .frame(width: size, height: size)
        .background(
          props.trackArgb.map { AnyShapeStyle(colorFromArgb($0)) } ?? AnyShapeStyle(.regularMaterial),
          in: Circle())
    }
  }

  private var size: CGFloat { CGFloat(props.size ?? 48) }

  private func spinner(_ tint: Color?) -> some View {
    ProgressView().controlSize(.large).tint(tint).scaleEffect(min(size / 40, 4))
  }
}

/// SwiftUI draws an indeterminate linear `ProgressView` as a spinner on iOS.
private struct IndeterminateBar: View {
  let track: Color?
  @State private var moving = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    GeometryReader { geometry in
      Capsule().fill(.tint)
        .frame(width: geometry.size.width * 0.35)
        .offset(x: reduceMotion ? geometry.size.width * 0.325
          : moving ? geometry.size.width : -geometry.size.width * 0.35)
    }
    .frame(height: 4)
    .background(track ?? Color(uiColor: .systemFill))
    .clipShape(Capsule())
    .onAppear {
      guard !reduceMotion else { return }
      withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: false)) { moving = true }
    }
    .accessibilityElement()
    .accessibilityAddTraits(.updatesFrequently)
  }
}

struct BadgeView: View {
  let label: String?
  let color: Color

  var body: some View {
    if let label {
      Text(label)
        .font(.caption2.bold())
        .foregroundStyle(.white)
        .lineLimit(1)
        .padding(.horizontal, 5)
        .frame(minWidth: 18, minHeight: 18)
        .background(color, in: Capsule())
    } else {
      Circle().fill(color).frame(width: 8, height: 8)
    }
  }
}

struct NativeBannerView: View {
  let props: WireBannerProps
  let onPress: @MainActor (Int) -> Void

  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    let tint = props.tintArgb.map(colorFromArgb)
    switch props.kind {
    case .tooltip:
      Text(props.message)
        .font(.footnote)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .modifier(FloatingSurface(radius: 12, opaque: reduceTransparency))
    case .snackbar:
      row(tint: tint)
        .modifier(FloatingSurface(radius: 22, opaque: reduceTransparency))
    case .banner:
      row(tint: tint)
        .background(
          (tint ?? .accentColor).opacity(0.14),
          in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
  }

  private func row(tint: Color?) -> some View {
    HStack(spacing: 12) {
      if let icon = props.icon {
        Image(systemName: sfSymbolName(for: icon))
          .font(.title3).foregroundStyle(tint ?? .accentColor).accessibilityHidden(true)
      }
      VStack(alignment: .leading, spacing: 2) {
        VStack(alignment: .leading, spacing: 2) {
          if let title = props.title { Text(title).font(.headline) }
          Text(props.message).font(.subheadline)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        // Very large text needs the full width, so the action moves below it.
        if textSize.isAccessibilitySize { action }
      }
      Spacer(minLength: 0)
      if !textSize.isAccessibilitySize { action }
      if props.closable {
        Button { onPress(-1) } label: {
          Image(systemName: "xmark").font(.footnote.bold()).foregroundStyle(.secondary)
            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }
        .accessibilityLabel(systemString("Close"))
      }
    }
    .buttonStyle(.borderless)
    .padding(.horizontal, 16)
    .padding(.vertical, 6)
    .frame(minHeight: 52)
  }

  @ViewBuilder
  private var action: some View {
    if let label = props.actionLabel {
      Button(label) { onPress(0) }.font(.subheadline.bold()).frame(minHeight: 44)
    }
  }
}

private struct FloatingSurface: ViewModifier {
  let radius: CGFloat
  let opaque: Bool

  func body(content: Content) -> some View {
    let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
    if opaque {
      content.background(Color(uiColor: .secondarySystemBackground), in: shape)
    } else if #available(iOS 26.0, *) {
      content.glassEffect(.regular, in: shape)
    } else {
      content.background(.regularMaterial, in: shape)
    }
  }
}

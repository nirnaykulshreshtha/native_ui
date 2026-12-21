import Flutter
import ImageIO
import SwiftUI

struct NativeRichTextView: View {
  let props: WireRichTextProps
  let fontScale: Double
  let fillWidth: Bool
  let onPress: @MainActor (Int) -> Void

  var body: some View {
    let (textAlignment, frameAlignment): (TextAlignment, Alignment) =
      switch props.align {
      case .start: (.leading, .leading)
      case .center: (.center, .center)
      case .end: (.trailing, .trailing)
      }
    Text(attributed)
      .multilineTextAlignment(textAlignment)
      .lineLimit(props.maxLines.map { Int($0) })
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: fillWidth ? .infinity : nil, alignment: frameAlignment)
      .environment(
        \.openURL,
        OpenURLAction { url in
          if let index = Int(url.lastPathComponent) { onPress(index) }
          return .handled
        })
  }

  private var baseFont: Font {
    switch props.role {
    case .display: .largeTitle
    case .headline: .title
    case .title: .headline
    case .body: .body
    case .label: .subheadline
    case .caption: .caption
    }
  }

  private var attributed: AttributedString {
    var result = AttributedString()
    for (index, span) in props.spans.enumerated() {
      var run = AttributedString(span.text)
      var font = span.fontSize.map { Font.system(size: CGFloat($0 * fontScale)) } ?? baseFont
      if let weight = span.fontWeight { font = font.weight(mapFontWeight(weight)) }
      if span.italic { font = font.italic() }
      run.font = font
      run.foregroundColor =
        span.colorArgb.map(colorFromArgb) ?? (span.tappable ? .accentColor : .primary)
      if span.underline { run.underlineStyle = .single }
      if span.strikethrough { run.strikethroughStyle = .single }
      if span.tappable { run.link = URL(string: "native-ui-kit://span/\(index)") }
      result.append(run)
    }
    return result
  }
}

/// Decoded images of one Flutter engine. `NSCache` empties itself when memory is
/// low and is safe to use from any thread.
final class NativeImageCache: @unchecked Sendable {
  private let cache = NSCache<NSString, UIImage>()

  init() {
    cache.totalCostLimit = 32 * 1024 * 1024
  }

  func load(_ source: WireImageSource) async -> UIImage? {
    guard let path = source.path else { return await NativeImageLoader.load(source) }
    let key = "\(source.kind.rawValue):\(path)" as NSString
    if let image = cache.object(forKey: key) { return image }
    let image = await NativeImageLoader.load(source)
    if let image, let pixels = image.cgImage {
      cache.setObject(image, forKey: key, cost: pixels.bytesPerRow * pixels.height)
    }
    return image
  }

  func removeAll() {
    cache.removeAllObjects()
  }
}

private struct NativeImagesKey: EnvironmentKey {
  static let defaultValue = NativeImageCache()
}

extension EnvironmentValues {
  var nativeImages: NativeImageCache {
    get { self[NativeImagesKey.self] }
    set { self[NativeImagesKey.self] = newValue }
  }
}

/// Decodes images off the main thread, scaled down to what a screen can show.
enum NativeImageLoader {
  private static let maxDownload = 32 * 1024 * 1024
  private static let maxPixels = 2048

  static func load(_ source: WireImageSource) async -> UIImage? {
    switch source.kind {
    case .memory:
      guard let data = source.bytes?.data else { return nil }
      return await decode(data)
    case .asset:
      guard let path = source.path, let file = assetFile(path) else { return nil }
      return await decode(file: file)
    case .file:
      guard let path = source.path else { return nil }
      return await decode(file: URL(fileURLWithPath: path))
    case .network:
      // URLSession's shared cache stores the downloaded bytes.
      guard let path = source.path, let url = URL(string: path),
        let (data, response) = try? await URLSession.shared.data(from: url),
        (response as? HTTPURLResponse)?.statusCode == 200,
        data.count <= maxDownload
      else { return nil }
      return await decode(data)
    }
  }

  /// Finds a Flutter asset, preferring the variant for the screen density.
  private static func assetFile(_ name: String) -> URL? {
    let parts = name.split(separator: "/")
    guard let last = parts.last else { return nil }
    let folder = parts.dropLast().joined(separator: "/")
    let prefix = folder.isEmpty ? "" : folder + "/"
    for variant in ["3.0x/", "2.0x/", ""] {
      let key = FlutterDartProject.lookupKey(forAsset: prefix + variant + last)
      if let path = Bundle.main.path(forResource: key, ofType: nil) {
        return URL(fileURLWithPath: path)
      }
    }
    return nil
  }

  private static func decode(file: URL) async -> UIImage? {
    await Task.detached {
      CGImageSourceCreateWithURL(file as CFURL, nil).flatMap(thumbnail)
    }.value
  }

  private static func decode(_ data: Data) async -> UIImage? {
    await Task.detached {
      CGImageSourceCreateWithData(data as CFData, nil).flatMap(thumbnail)
    }.value
  }

  private static func thumbnail(_ source: CGImageSource) -> UIImage? {
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceShouldCacheImmediately: true,
      kCGImageSourceThumbnailMaxPixelSize: maxPixels,
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
      .map { UIImage(cgImage: $0) }
  }
}

struct LoadedImage: View {
  let source: WireImageSource
  let fit: WireImageFit
  var tint: Color?
  var onLoaded: (@MainActor (Bool) -> Void)?

  @State private var image: UIImage?
  @State private var failed = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.nativeImages) private var images

  var body: some View {
    Color.clear
      .overlay {
        if let image {
          let rendered = Image(uiImage: image)
            .renderingMode(tint == nil ? .original : .template).resizable()
          Group {
            switch fit {
            case .contain: rendered.scaledToFit()
            case .cover: rendered.scaledToFill()
            case .fill: rendered
            }
          }
          .foregroundStyle(tint ?? .primary)
          .transition(.opacity)
        } else {
          Color(uiColor: .secondarySystemFill)
          if failed { Image(systemName: "photo").foregroundStyle(.secondary) }
        }
      }
      .clipped()
      .task(id: source) {
        let loaded = await images.load(source)
        guard !Task.isCancelled else { return }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
          image = loaded
          failed = loaded == nil
        }
        onLoaded?(loaded != nil)
      }
  }
}

struct NativeImageView: View {
  let props: WireImageProps
  let onLoaded: @MainActor (Bool) -> Void

  var body: some View {
    LoadedImage(
      source: props.source, fit: props.fit, tint: props.tintArgb.map(colorFromArgb),
      onLoaded: onLoaded
    )
    .clipShape(RoundedRectangle(cornerRadius: CGFloat(props.cornerRadius), style: .continuous))
    .accessibilityElement()
    .accessibilityAddTraits(.isImage)
  }
}

struct NativeCarouselView: View {
  let props: WireCarouselProps
  let onPress: @MainActor (Int) -> Void

  var body: some View {
    GeometryReader { geometry in
      let inset = CGFloat(props.contentInset)
      let available = geometry.size.width - inset * 2
      let width =
        props.kind == .hero
        ? max(80, available - 32) : min(CGFloat(props.itemWidth), max(80, available))
      ScrollView(.horizontal, showsIndicators: false) {
        LazyHStack(spacing: CGFloat(props.spacing)) {
          ForEach(Array(props.items.enumerated()), id: \.offset) { index, item in
            Button { onPress(index) } label: { card(item) }
              .buttonStyle(.plain)
              .frame(width: width, height: CGFloat(props.height))
              .modifier(CarouselItemTransition(active: props.kind != .uncontained))
              .accessibilityLabel(
                item.semanticLabel
                  ?? [item.title, item.subtitle].compactMap { $0 }.joined(separator: ", "))
          }
        }
        .modifier(SnapTargetModifier())
      }
      .modifier(SnapScrollModifier(inset: inset))
    }
    .frame(height: CGFloat(props.height))
  }

  private func card(_ item: WireCarouselItem) -> some View {
    ZStack(alignment: .bottomLeading) {
      item.colorArgb.map(colorFromArgb) ?? Color(uiColor: .secondarySystemFill)
      if let image = item.image { LoadedImage(source: image, fit: .cover) }
      if item.title != nil || item.subtitle != nil {
        LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
        VStack(alignment: .leading, spacing: 2) {
          if let title = item.title { Text(title).font(.headline) }
          if let subtitle = item.subtitle { Text(subtitle).font(.subheadline).opacity(0.85) }
        }
        .foregroundStyle(.white)
        .padding(16)
      }
    }
    .clipShape(RoundedRectangle(cornerRadius: CGFloat(props.cornerRadius), style: .continuous))
    .contentShape(Rectangle())
  }
}

private struct CarouselItemTransition: ViewModifier {
  let active: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    if #available(iOS 17.0, *), active, !reduceMotion {
      content.scrollTransition(axis: .horizontal) { view, phase in
        view.scaleEffect(phase.isIdentity ? 1 : 0.9).opacity(phase.isIdentity ? 1 : 0.75)
      }
    } else {
      content
    }
  }
}

private struct SnapTargetModifier: ViewModifier {
  func body(content: Content) -> some View {
    if #available(iOS 17.0, *) { content.scrollTargetLayout() } else { content }
  }
}

private struct SnapScrollModifier: ViewModifier {
  let inset: CGFloat

  func body(content: Content) -> some View {
    if #available(iOS 17.0, *) {
      content.scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, inset, for: .scrollContent)
    } else {
      content
    }
  }
}

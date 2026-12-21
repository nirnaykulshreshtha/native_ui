import Testing
import UIKit
@testable import native_ui_kit

@MainActor
private final class RecordingSwiftEventSink: NativeViewEventSink {
  struct SizeRecord {
    let viewId: String
    let generation: Int64
    let revision: Int64
    let width: Double
    let height: Double
  }

  var events: [WireViewEvent] = []
  var sizes: [SizeRecord] = []
  var diagnostics: [WireDiagnostic] = []

  func sendEvent(_ event: WireViewEvent) {
    events.append(event)
  }

  func sendMeasuredSizeChanged(
    viewId: String,
    generation: Int64,
    revision: Int64,
    width: Double,
    height: Double
  ) {
    sizes.append(
      SizeRecord(
        viewId: viewId,
        generation: generation,
        revision: revision,
        width: width,
        height: height
      )
    )
  }

  func sendDiagnostic(_ diagnostic: WireDiagnostic) {
    diagnostics.append(diagnostic)
  }
}

private func makeIosButtonConfig(
  protocolMajor: Int64 = ProtocolSpec.protocolMajor,
  viewId: String = "btn_ios_1",
  generation: Int64 = 1,
  revision: Int64 = 1,
  actionId: String = "act_1_1",
  label: String? = "Glass Action",
  icon: WireIconToken? = nil,
  enabled: Bool = true,
  loading: Bool = false,
  iosOptions: WireIosButtonOptions? = nil
) -> WireViewConfig {
  WireViewConfig(
    protocolMajor: protocolMajor,
    protocolMinor: ProtocolSpec.protocolMinor,
    viewId: viewId,
    generation: generation,
    revision: revision,
    actionId: actionId,
    enabled: enabled,
    ackedEventSequence: 0,
    fillWidth: false,
    fillHeight: false,
    theme: WireThemeContext(
      brightnessOverride: .system,
      fontScale: 1.0,
      textDirection: .ltr
    ),
    props: WireButtonProps(
      label: label,
      icon: icon,
      iconPosition: .leading,
      variant: .glassProminent,
      loading: loading,
      iosOptions: iosOptions
    )
  )
}

struct RunnerTests {
  @Test func protocolCapabilitiesAndPayloadValidation() {
    #expect(ProtocolSpec.supportedComponents.contains(ProtocolSpec.compButton))

    let valid = makeIosButtonConfig(
      label: "Glass Pay",
      icon: .check,
      iosOptions: WireIosButtonOptions(
        style: .customGlass,
        glass: WireLiquidGlassConfig(variant: .clear, tintArgb: 0xFF007AFF, interactive: true),
        role: .confirm,
        borderShape: .roundedRectangle,
        cornerRadius: 16.0,
        controlSize: .large,
        sizing: .fitted,
        repeatBehavior: .enabled,
        symbolRenderingMode: .hierarchical,
        contentPadding: WireEdgeInsets(start: 16, top: 10, end: 16, bottom: 10)
      )
    )
    if case .invalid(_, let msg) = ProtocolSpec.validateViewConfig(valid) {
      Issue.record("Expected valid config, got invalid: \(msg)")
    }

    let badProto = makeIosButtonConfig(protocolMajor: 42)
    switch ProtocolSpec.validateViewConfig(badProto) {
    case .valid:
      Issue.record("Expected unsupportedProtocol error")
    case .invalid(let code, _):
      #expect(code == .unsupportedProtocol)
    }

    let negativeRadius = makeIosButtonConfig(
      iosOptions: WireIosButtonOptions(cornerRadius: -4.0)
    )
    switch ProtocolSpec.validateViewConfig(negativeRadius) {
    case .valid:
      Issue.record("Expected negative cornerRadius rejection")
    case .invalid(let code, _):
      #expect(code == .invalidPayload)
    }
  }

  @Test @MainActor func registryIsolationRevisionsPressAndDisposal() {
    let sinkA = RecordingSwiftEventSink()
    let sinkB = RecordingSwiftEventSink()
    let registryA = NativeViewRegistry(engineId: 10, eventSink: sinkA)
    let registryB = NativeViewRegistry(engineId: 20, eventSink: sinkB)

    #expect(registryA.createOrUpdateView(makeIosButtonConfig(viewId: "shared")).accepted)
    #expect(registryB.createOrUpdateView(makeIosButtonConfig(viewId: "shared")).accepted)
    #expect(registryA.activeViewCount() == 1)
    #expect(registryB.activeViewCount() == 1)

    let duplicateRev = registryA.createOrUpdateView(makeIosButtonConfig(viewId: "shared", revision: 1))
    #expect(!duplicateRev.accepted)
    #expect(duplicateRev.errorCode == .staleViewOrEvent)

    let stateA = registryA.getOrCreate(viewId: "shared")
    stateA.emitPressed()
    #expect(sinkA.events.count == 1)
    #expect(sinkA.events.first?.payload is WirePressedEvent)
    #expect(sinkB.events.isEmpty)

    // Loading and disabled views never emit.
    _ = registryA.createOrUpdateView(makeIosButtonConfig(viewId: "shared", revision: 2, loading: true))
    stateA.emitPressed()
    _ = registryA.createOrUpdateView(makeIosButtonConfig(viewId: "shared", revision: 3, enabled: false))
    stateA.emitPressed()
    #expect(sinkA.events.count == 1)

    stateA.reportMeasuredSize(width: 120.0, height: 44.0)
    stateA.reportMeasuredSize(width: 120.3, height: 44.2)
    #expect(sinkA.sizes.count == 1)
    stateA.reportMeasuredSize(width: 122.0, height: 44.0)
    #expect(sinkA.sizes.count == 2)

    registryA.updateConstraints(
      viewId: "shared",
      generation: 1,
      revision: 4,
      maxWidth: 260.0,
      maxHeight: nil
    )
    #expect(stateA.constraintMaxWidth == 260.0)

    registryA.disposeAll()
    #expect(stateA.disposed)
    let afterDispose = registryA.createOrUpdateView(makeIosButtonConfig(viewId: "after"))
    #expect(!afterDispose.accepted)
    #expect(afterDispose.errorCode == .lifecycleMisuse)
  }

  @Test @MainActor func swiftUiPlatformViewPreservesLiquidGlassTransparency() {
    let sink = RecordingSwiftEventSink()
    let registry = NativeViewRegistry(engineId: 1, eventSink: sink)
    _ = registry.createOrUpdateView(makeIosButtonConfig(viewId: "glass_view"))

    let platformView = SwiftUiPlatformView(
      frame: CGRect(x: 0, y: 0, width: 180, height: 48),
      logicalViewId: "glass_view",
      registry: registry,
      hostViewController: nil
    )
    let uiView = platformView.view()
    #expect(uiView.backgroundColor == .clear)
    #expect(uiView.isOpaque == false)
    #expect(uiView.clipsToBounds == false)
    #expect(uiView.subviews.count == 1)
  }

  @Test @MainActor func measuredSizeMeetsMinimumTouchTargetAndStretches() async throws {
    let sink = RecordingSwiftEventSink()
    let registry = NativeViewRegistry(engineId: 1, eventSink: sink)
    func measure(_ id: String, _ options: WireIosButtonOptions) async throws -> RecordingSwiftEventSink.SizeRecord {
      _ = registry.createOrUpdateView(makeIosButtonConfig(viewId: id, label: "Go", iosOptions: options))
      registry.updateConstraints(viewId: id, generation: 1, revision: 2, maxWidth: 300, maxHeight: nil)
      let platformView = SwiftUiPlatformView(
        frame: CGRect(x: 0, y: 0, width: 300, height: 44),
        logicalViewId: id,
        registry: registry,
        hostViewController: nil
      )
      try await Task.sleep(nanoseconds: 200_000_000)
      _ = platformView.view()
      return try #require(sink.sizes.last { $0.viewId == id })
    }

    let plain = try await measure("plain", WireIosButtonOptions(style: .plain))
    #expect(plain.width >= 44 && plain.height >= 44)
    #expect(plain.width < 300)
    let mini = try await measure("mini", WireIosButtonOptions(style: .glass, controlSize: .mini))
    #expect(mini.height >= 44)
    let flexible = try await measure("flex", WireIosButtonOptions(style: .glassProminent, sizing: .flexible))
    #expect(abs(flexible.width - 300) < 1)
  }

  @Test func catalogPayloadValidation() {
    let item = WireItem(
      icon: .home, label: "Home", enabled: true, prominent: false, destructive: false,
      isSearch: false)
    func tabs(_ selected: Int64, _ items: [WireItem]) -> WireDestinationsProps {
      WireDestinationsProps(
        kind: .bottomBar, items: items, selectedIndex: selected, bottomInset: 0,
        scrollable: false, showLabels: true)
    }
    func isValid(_ props: WireComponentProps) -> Bool {
      if case .valid = ProtocolSpec.validateViewConfig(makeConfig(props)) { return true }
      return false
    }
    var unnamed = item
    unnamed.icon = nil
    unnamed.label = nil
    #expect(isValid(tabs(1, [item, item])))
    #expect(!isValid(tabs(2, [item, item])))
    #expect(!isValid(tabs(0, [unnamed, item])))
    #expect(!isValid(WireSurfaceProps(style: .filled, cornerRadius: -1)))
    #expect(isValid(listProps(value: false)))
  }

  @Test @MainActor func optimisticValuesWaitForDartReply() {
    let sink = RecordingSwiftEventSink()
    let registry = NativeViewRegistry(engineId: 1, eventSink: sink)
    let state = registry.getOrCreate(viewId: "list")
    func value() -> Bool? { (state.config?.props as? WireListSectionProps)?.rows[0].value }

    #expect(registry.createOrUpdateView(makeConfig(listProps(value: false))).accepted)
    state.toggleRow(0, to: true)
    #expect(value() == true)
    #expect((sink.events.last?.payload as? WireItemToggledEvent)?.value == true)

    // Built before Dart saw the toggle: keep the user's choice.
    _ = registry.createOrUpdateView(makeConfig(listProps(value: false), revision: 2, acked: 0))
    #expect(value() == true)
    // Dart saw it and declined.
    _ = registry.createOrUpdateView(makeConfig(listProps(value: false), revision: 3, acked: 1))
    #expect(value() == false)
  }

  @Test func controlPayloadValidation() {
    func isValid(_ props: WireComponentProps) -> Bool {
      if case .valid = ProtocolSpec.validateViewConfig(makeConfig(props)) { return true }
      return false
    }
    func image(_ kind: WireImageKind, _ path: String?) -> Bool {
      isValid(
        WireImageProps(
          source: WireImageSource(kind: kind, path: path), fit: .cover, cornerRadius: 0))
    }
    #expect(isValid(sliderProps()))
    #expect(!isValid(sliderProps(start: 11)))
    #expect(!isValid(sliderProps(start: .nan)))
    #expect(isValid(fieldProps("a")))
    #expect(!isValid(fieldProps("a", maxLength: 0)))
    #expect(image(.network, "https://example.com/a.png"))
    #expect(!image(.network, "file:///etc/hosts"))
    #expect(image(.asset, "assets/a.png"))
    #expect(!image(.asset, "assets/../../secret"))
    #expect(!image(.file, "/data/../a.png"))
    #expect(!image(.file, nil))
  }

  @Test @MainActor func textSurvivesOlderRepliesAndDragsEndWithTheLastValue() {
    let sink = RecordingSwiftEventSink()
    let registry = NativeViewRegistry(engineId: 1, eventSink: sink)
    let field = registry.getOrCreate(viewId: "field")
    func text() -> String? { (field.config?.props as? WireTextFieldProps)?.text }
    func reply(_ value: String, revision: Int64, acked: Int64) {
      _ = registry.createOrUpdateView(
        makeConfig(fieldProps(value), viewId: "field", revision: revision, acked: acked))
    }
    reply("a", revision: 1, acked: 0)
    field.setText("ab")
    field.setText("abc")
    reply("ab", revision: 2, acked: 1)
    #expect(text() == "abc")
    reply("", revision: 3, acked: 2)
    #expect(text() == "")

    let slider = registry.getOrCreate(viewId: "slider")
    _ = registry.createOrUpdateView(makeConfig(sliderProps(), viewId: "slider"))
    slider.setRange(.start, 2, nil)
    slider.setRange(.change, 7, nil)
    slider.setRange(.end, 2, nil)
    let last = sink.events.last?.payload as? WireRangeEvent
    #expect(last?.phase == .end)
    #expect(last?.start == 7)
  }

  @Test @MainActor func everyComponentRendersAndMeasures() async throws {
    let sink = RecordingSwiftEventSink()
    let registry = NativeViewRegistry(engineId: 1, eventSink: sink)
    let items = [WireIconToken.home, .search].map {
      WireItem(
        icon: $0, label: "Item", badge: "2", enabled: true, prominent: false, destructive: false,
        isSearch: false)
    }
    func destinations(_ kind: WireDestinationsKind) -> WireDestinationsProps {
      WireDestinationsProps(
        kind: kind, items: items, selectedIndex: 0, bottomInset: 34, scrollable: false,
        showLabels: true)
    }
    func toolbar(_ kind: WireToolbarKind) -> WireToolbarProps {
      WireToolbarProps(
        kind: kind, items: items, vertical: false, vibrant: false, spacing: 8, bottomInset: 0)
    }
    let cases: [(String, WireComponentProps, ClosedRange<Double>)] = [
      (
        "text",
        WireTextProps(
          text: "Hello", role: .body, align: .start, emphasized: false, isHeading: false), 15...40
      ),
      ("icon", WireIconProps(icon: .star, size: 24, effect: WireSymbolEffect.none), 24...24),
      ("bottomBar", destinations(.bottomBar), 83...83),
      ("tabs", destinations(.tabs), 44...60),
      ("floating", toolbar(.floating), 48...64),
      ("docked", toolbar(.docked), 49...70),
      ("list", listProps(value: true), 88...260),
    ]
    for (id, props, height) in cases {
      let outcome = registry.createOrUpdateView(makeConfig(props, viewId: id, fillWidth: true))
      #expect(outcome.accepted, "\(id)")
      registry.updateConstraints(viewId: id, generation: 1, revision: 2, maxWidth: 360, maxHeight: nil)
      let view = SwiftUiPlatformView(
        frame: CGRect(x: 0, y: 0, width: 360, height: 60),
        logicalViewId: id,
        registry: registry,
        hostViewController: nil
      )
      try await Task.sleep(nanoseconds: 200_000_000)
      _ = view.view()
      let size = try #require(sink.sizes.last { $0.viewId == id }, "\(id)")
      #expect(height.contains(size.height), "\(id) measured \(size.width) x \(size.height)")
    }
  }
}

private func sliderProps(start: Double = 2) -> WireSliderProps {
  WireSliderProps(start: start, min: 0, max: 10, steps: 0)
}

private func fieldProps(_ text: String, maxLength: Int64? = nil) -> WireTextFieldProps {
  WireTextFieldProps(
    kind: .field, style: .automatic, text: text, secure: false, readOnly: false,
    autocorrect: true, keyboardType: .text, inputAction: .done, capitalization: .none,
    maxLength: maxLength, minLines: 1, maxLines: 1, focused: false)
}

private func listProps(value: Bool) -> WireListSectionProps {
  WireListSectionProps(
    header: "Header",
    rows: [
      WireListRow(
        title: "Wi-Fi", accessory: .toggle, value: value, enabled: true, tappable: false,
        destructive: false),
      WireListRow(
        title: "VPN", trailingText: "Off", accessory: .disclosure, value: false, enabled: true,
        tappable: true, destructive: false),
    ],
    inset: true
  )
}

private func makeConfig(
  _ props: WireComponentProps,
  viewId: String = "list",
  revision: Int64 = 1,
  acked: Int64 = 0,
  fillWidth: Bool = false
) -> WireViewConfig {
  var config = makeIosButtonConfig(viewId: viewId, revision: revision)
  config.props = props
  config.ackedEventSequence = acked
  config.fillWidth = fillWidth
  return config
}

@Test func textScalesMatchSystemSizes() {
  #expect(dynamicTypeSize(forFontScale: 1.0) == .large)
  #expect(dynamicTypeSize(forFontScale: 0.82) == .xSmall)
  #expect(dynamicTypeSize(forFontScale: 1.35) == .xxxLarge)
  #expect(dynamicTypeSize(forFontScale: 2.0) == .accessibility2)
  #expect(dynamicTypeSize(forFontScale: 9.0) == .accessibility5)
}

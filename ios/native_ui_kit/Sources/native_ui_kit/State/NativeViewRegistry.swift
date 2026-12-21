import Combine
import Foundation
import UIKit

@MainActor
protocol NativeViewEventSink: AnyObject {
  func sendEvent(_ event: WireViewEvent)

  func sendMeasuredSizeChanged(
    viewId: String,
    generation: Int64,
    revision: Int64,
    width: Double,
    height: Double
  )

  func sendDiagnostic(_ diagnostic: WireDiagnostic)
}

@MainActor
final class PigeonViewEventSink: NativeViewEventSink {
  private let flutterApi: NativeUiFlutterApi

  init(flutterApi: NativeUiFlutterApi) {
    self.flutterApi = flutterApi
  }

  func sendEvent(_ event: WireViewEvent) {
    Task { @MainActor in
      try? await self.flutterApi.onViewEvent(event: event)
    }
  }

  func sendMeasuredSizeChanged(
    viewId: String,
    generation: Int64,
    revision: Int64,
    width: Double,
    height: Double
  ) {
    Task { @MainActor in
      try? await self.flutterApi.onMeasuredSizeChanged(
        viewId: viewId,
        generation: generation,
        revision: revision,
        width: width,
        height: height
      )
    }
  }

  func sendDiagnostic(_ diagnostic: WireDiagnostic) {
    Task { @MainActor in
      try? await self.flutterApi.onDiagnostic(diagnostic: diagnostic)
    }
  }
}

@MainActor
final class NativeViewState: ObservableObject {
  let viewId: String
  private unowned let eventSink: NativeViewEventSink

  @Published private(set) var config: WireViewConfig?
  private(set) var constraintMaxWidth: Double?
  private(set) var constraintMaxHeight: Double?

  var onMeasureRequested: (() -> Void)?

  private var appliedGeneration: Int64 = 0
  private var appliedRevision: Int64 = 0
  private var constraintRevision: Int64 = 0
  private var eventSequence: Int64 = 0
  private var lastReportedWidth: Double?
  private var lastReportedHeight: Double?
  private(set) var disposed = false

  let images: NativeImageCache

  init(viewId: String, eventSink: NativeViewEventSink, images: NativeImageCache) {
    self.viewId = viewId
    self.images = images
    self.eventSink = eventSink
  }

  func applyConfig(_ next: WireViewConfig) -> WireApplyResult {
    if disposed {
      return WireApplyResult(
        accepted: false,
        errorCode: .lifecycleMisuse,
        errorMessage: "Native view \(viewId) was already disposed."
      )
    }
    if next.generation < appliedGeneration {
      return WireApplyResult(
        accepted: false,
        errorCode: .staleViewOrEvent,
        errorMessage: "Stale generation \(next.generation) < \(appliedGeneration)."
      )
    }
    if next.generation == appliedGeneration && next.revision <= appliedRevision {
      return WireApplyResult(
        accepted: false,
        errorCode: .staleViewOrEvent,
        errorMessage: "Non-monotonic revision \(next.revision) <= \(appliedRevision)."
      )
    }

    if next.generation > appliedGeneration {
      appliedGeneration = next.generation
      lastReportedWidth = nil
      lastReportedHeight = nil
    }
    var next = next
    if next.ackedEventSequence < eventSequence, let current = config {
      // Dart built this before it handled our latest event, so its controlled
      // values are older than what the user just chose.
      next.props = next.props.keepingControlledValues(of: current.props)
    }
    appliedRevision = next.revision
    constraintRevision = next.revision
    constraintMaxWidth = next.maxConstraintWidth
    constraintMaxHeight = next.maxConstraintHeight
    config = next
    onMeasureRequested?()
    return WireApplyResult(accepted: true)
  }

  func applyConstraints(
    generation: Int64,
    revision: Int64,
    maxWidth: Double?,
    maxHeight: Double?
  ) {
    if disposed { return }
    if generation != appliedGeneration || revision < appliedRevision { return }
    appliedRevision = revision
    constraintRevision = revision
    let changed = constraintMaxWidth != maxWidth || constraintMaxHeight != maxHeight
    constraintMaxWidth = maxWidth
    constraintMaxHeight = maxHeight
    if changed {
      onMeasureRequested?()
    }
  }

  /// Sends a user event to Dart unless the view is disposed or not interactive.
  func emit(_ payload: WireEventPayload) {
    guard !disposed, let current = config else { return }
    guard current.enabled, !current.actionId.isEmpty else { return }
    eventSequence += 1
    eventSink.sendEvent(
      WireViewEvent(
        viewId: viewId,
        generation: current.generation,
        revision: current.revision,
        eventSequence: eventSequence,
        actionId: current.actionId,
        payload: payload
      )
    )
  }

  /// Shows the user's choice at once. Dart confirms or reverts it in its reply.
  func selectDestination(_ index: Int) {
    guard var props = config?.props as? WireDestinationsProps else { return }
    props.selectedIndex = Int64(index)
    config?.props = props
    emit(WireItemPressedEvent(index: Int64(index)))
  }

  func toggleRow(_ index: Int, to value: Bool) {
    guard var props = config?.props as? WireListSectionProps,
      props.rows.indices.contains(index)
    else { return }
    props.rows[index].value = value
    config?.props = props
    emit(WireItemToggledEvent(index: Int64(index), value: value))
  }

  /// Applies a user's change at once, then tells Dart about it.
  private func change<P: WireComponentProps>(
    _ type: P.Type, event: WireEventPayload, _ update: (inout P) -> Void
  ) {
    guard let current = config, current.enabled, var props = current.props as? P else { return }
    update(&props)
    config?.props = props
    emit(event)
  }

  func setToggle(_ value: Bool?) {
    change(WireToggleProps.self, event: WireToggledEvent(value: value)) { $0.value = value }
  }

  func setIconToggle(_ value: Bool) {
    change(WireIconButtonProps.self, event: WireToggledEvent(value: value)) { $0.selected = value }
  }

  func setRange(_ phase: WireChangePhase, _ start: Double, _ end: Double?) {
    // The end of a drag must report the last value, not the one the view was
    // built with.
    var (start, end) = (start, end)
    if phase == .end, let props = config?.props as? WireSliderProps {
      (start, end) = (props.start, props.end)
    }
    let event = WireRangeEvent(phase: phase, start: start, end: end)
    change(WireSliderProps.self, event: event) {
      $0.start = start
      $0.end = end
    }
  }

  func setStepper(_ value: Double) {
    let event = WireRangeEvent(phase: .change, start: value, end: nil)
    change(WireStepperProps.self, event: event) { $0.value = value }
  }

  func selectOption(_ index: Int) {
    let event = WireItemPressedEvent(index: Int64(index))
    change(WirePickerProps.self, event: event) { $0.selectedIndex = Int64(index) }
  }

  func pressGroupItem(_ index: Int) {
    let event = WireItemPressedEvent(index: Int64(index))
    change(WireButtonGroupProps.self, event: event) {
      if $0.selection == .single { $0.selected = [Int64(index)] }
    }
  }

  func toggleGroupItem(_ index: Int, _ value: Bool) {
    let event = WireItemToggledEvent(index: Int64(index), value: value)
    change(WireButtonGroupProps.self, event: event) {
      $0.selected.removeAll { $0 == Int64(index) }
      if value { $0.selected.append(Int64(index)) }
    }
  }

  func setText(_ text: String) {
    change(WireTextFieldProps.self, event: WireTextChangedEvent(text: text)) { $0.text = text }
    onMeasureRequested?()
  }

  func setFocused(_ focused: Bool) {
    change(WireTextFieldProps.self, event: WireFocusEvent(focused: focused)) {
      $0.focused = focused
    }
  }

  func setDates(_ start: Int64?, _ end: Int64?) {
    change(WireDateProps.self, event: WireDateEvent(startMs: start, endMs: end)) {
      $0.startMs = start
      $0.endMs = end
    }
  }

  func pressItem(_ index: Int) {
    emit(WireItemPressedEvent(index: Int64(index)))
  }

  func reportMeasuredSize(width: Double, height: Double) {
    guard !disposed, let current = config else { return }
    guard width.isFinite, height.isFinite, width > 0, height > 0 else { return }
    if let prevW = lastReportedWidth, let prevH = lastReportedHeight,
      abs(prevW - width) < 0.5 && abs(prevH - height) < 0.5
    {
      return
    }
    lastReportedWidth = width
    lastReportedHeight = height
    let rev = max(appliedRevision, constraintRevision)
    eventSink.sendMeasuredSizeChanged(
      viewId: viewId,
      generation: current.generation,
      revision: rev,
      width: width,
      height: height
    )
  }

  func markDisposed() {
    disposed = true
    onMeasureRequested = nil
    // The config stays: Flutter can show the view for another frame, and
    // without a config it would turn blank.
  }
}

extension WireComponentProps {
  /// Copies the values native may have changed optimistically from [current].
  func keepingControlledValues(of current: WireComponentProps) -> WireComponentProps {
    if var next = self as? WireDestinationsProps,
      let current = current as? WireDestinationsProps,
      next.items.indices.contains(Int(current.selectedIndex))
    {
      next.selectedIndex = current.selectedIndex
      return next
    }
    if var next = self as? WireListSectionProps,
      let current = current as? WireListSectionProps,
      next.rows.count == current.rows.count
    {
      for index in next.rows.indices {
        next.rows[index].value = current.rows[index].value
      }
      return next
    }
    switch (self, current) {
    case (var next as WireToggleProps, let current as WireToggleProps):
      next.value = current.value
      return next
    case (var next as WireIconButtonProps, let current as WireIconButtonProps):
      if next.selected != nil { next.selected = current.selected }
      return next
    case (var next as WireSliderProps, let current as WireSliderProps)
    where current.start >= next.min && (current.end ?? current.start) <= next.max
      && (next.end == nil) == (current.end == nil):
      next.start = current.start
      next.end = current.end
      return next
    case (var next as WireStepperProps, let current as WireStepperProps)
    where (next.min...next.max).contains(current.value):
      next.value = current.value
      return next
    case (var next as WirePickerProps, let current as WirePickerProps)
    where current.selectedIndex < Int64(next.options.count):
      next.selectedIndex = current.selectedIndex
      return next
    case (var next as WireButtonGroupProps, let current as WireButtonGroupProps)
    where next.items.count == current.items.count:
      next.selected = current.selected
      return next
    case (var next as WireTextFieldProps, let current as WireTextFieldProps):
      next.text = current.text
      next.focused = current.focused
      return next
    case (var next as WireDateProps, let current as WireDateProps):
      next.startMs = current.startMs
      next.endMs = current.endMs
      return next
    default:
      return self
    }
  }
}

@MainActor
final class NativeViewRegistry {
  let engineId: Int64
  private let eventSink: NativeViewEventSink
  private var views: [String: NativeViewState] = [:]
  private var registryDisposed = false
  private let images = NativeImageCache()

  init(engineId: Int64, eventSink: NativeViewEventSink) {
    self.engineId = engineId
    self.eventSink = eventSink
  }

  func getOrCreate(viewId: String) -> NativeViewState {
    if let existing = views[viewId] {
      return existing
    }
    let state = NativeViewState(viewId: viewId, eventSink: eventSink, images: images)
    views[viewId] = state
    return state
  }

  func createOrUpdateView(_ config: WireViewConfig) -> WireApplyResult {
    if registryDisposed {
      return WireApplyResult(
        accepted: false,
        errorCode: .lifecycleMisuse,
        errorMessage: "NativeViewRegistry for engine \(engineId) is disposed."
      )
    }

    switch ProtocolSpec.validateViewConfig(config) {
    case .invalid(let code, let message):
      eventSink.sendDiagnostic(
        WireDiagnostic(
          viewId: config.viewId,
          code: code,
          message: message,
          platformVersion: "iOS \(UIDevice.current.systemVersion)"
        )
      )
      return WireApplyResult(accepted: false, errorCode: code, errorMessage: message)
    case .valid:
      break
    }

    let state = getOrCreate(viewId: config.viewId)
    let result = state.applyConfig(config)
    if !result.accepted {
      eventSink.sendDiagnostic(
        WireDiagnostic(
          viewId: config.viewId,
          code: result.errorCode ?? .rendererFailure,
          message: result.errorMessage ?? "Failed to apply view config.",
          platformVersion: "iOS \(UIDevice.current.systemVersion)"
        )
      )
    }
    return result
  }

  func updateConstraints(
    viewId: String,
    generation: Int64,
    revision: Int64,
    maxWidth: Double?,
    maxHeight: Double?
  ) {
    guard !registryDisposed, let state = views[viewId] else { return }
    state.applyConstraints(
      generation: generation,
      revision: revision,
      maxWidth: maxWidth,
      maxHeight: maxHeight
    )
  }

  func disposeView(viewId: String) {
    guard let removed = views.removeValue(forKey: viewId) else { return }
    removed.markDisposed()
  }

  func disposeAll() {
    registryDisposed = true
    images.removeAll()
    let all = Array(views.values)
    views.removeAll()
    for state in all {
      state.markDisposed()
    }
  }

  func activeViewCount() -> Int {
    views.count
  }
}

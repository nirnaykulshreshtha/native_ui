import Flutter
import UIKit

@MainActor
public final class NativeUiPlugin: NSObject, FlutterPlugin, NativeUiHostApi {
  static let viewType = "dev.nativeui.native_ui_kit/view"

  private let engineId: Int64
  private let eventSink: PigeonViewEventSink
  private let registry: NativeViewRegistry

  init(registrar: FlutterPluginRegistrar) {
    let resolvedEngineId = registrar.engineIdentifier
    let api = NativeUiFlutterApi(binaryMessenger: registrar.messenger())
    let sink = PigeonViewEventSink(flutterApi: api)
    self.engineId = resolvedEngineId
    self.eventSink = sink
    self.registry = NativeViewRegistry(engineId: resolvedEngineId, eventSink: sink)
    super.init()
  }

  public nonisolated static func register(with registrar: FlutterPluginRegistrar) {
    MainActor.assumeIsolated {
      let instance = NativeUiPlugin(registrar: registrar)
      registrar.publish(instance)
      NativeUiHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
      let factory = SwiftUiPlatformViewFactory(
        registry: instance.registry,
        hostViewController: registrar.viewController
      )
      registrar.register(factory, withId: Self.viewType)
    }
  }

  public nonisolated func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    MainActor.assumeIsolated {
      NativeUiHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: nil)
      self.registry.disposeAll()
    }
  }

  nonisolated func getCapabilities() throws -> WireCapabilities {
    let (engineId, systemVersion) = MainActor.assumeIsolated {
      (self.engineId, UIDevice.current.systemVersion)
    }
    return WireCapabilities(
      backend: .swiftui,
      backendVersion: "swiftui-ios15+",
      osVersion: "iOS \(systemVersion)",
      engineId: engineId,
      protocolMajor: ProtocolSpec.protocolMajor,
      protocolMinor: ProtocolSpec.protocolMinor,
      supportedComponents: ProtocolSpec.supportedComponents,
      supportedFeatures: ProtocolSpec.supportedFeatures
    )
  }

  nonisolated func getColors(theme: WireThemeContext) throws -> WireColors {
    MainActor.assumeIsolated { resolveWireColors(theme) }
  }

  nonisolated func createOrUpdateView(config: WireViewConfig) throws -> WireApplyResult {
    MainActor.assumeIsolated {
      self.registry.createOrUpdateView(config)
    }
  }

  nonisolated func updateViewConstraints(
    viewId: String,
    generation: Int64,
    revision: Int64,
    maxWidth: Double?,
    maxHeight: Double?
  ) throws {
    MainActor.assumeIsolated {
      self.registry.updateConstraints(
        viewId: viewId,
        generation: generation,
        revision: revision,
        maxWidth: maxWidth,
        maxHeight: maxHeight
      )
    }
  }

  nonisolated func disposeView(viewId: String) throws {
    MainActor.assumeIsolated {
      self.registry.disposeView(viewId: viewId)
    }
  }
}

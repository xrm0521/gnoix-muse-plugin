import Foundation
import SwiftUI
import GnoixPluginKit

/// Muse 插件入口：宿主 dlopen 后按 manifest.entryClass 找到本类并调用 register()。
@objc(MusePluginEntry)
@MainActor
public final class MusePluginEntry: NSObject, GnoixPluginEntryPoint {
    public static func register() {
        ModuleRegistry.shared.register(
            RegisteredModule(
                descriptor: MuseModule.descriptor,
                capabilities: MuseModule.capabilities,
                makeModule: { MuseModule() }
            )
        )
    }
}

@MainActor
public final class MuseModule: GnoixModule {
    public static var descriptor = GnoixModuleDescriptor(
        id: "muse",
        title: "Muse",
        iconSystemName: "bubble.left.and.bubble.right.fill",
        order: 150,
        version: "0.1.0"
    )
    public static var capabilities: Set<GnoixCapability> = [.largeCache, .localNetwork]

    public init() {}

    public func makeRootView(context: GnoixModuleContext) -> AnyView {
        AnyView(MuseRootView())
    }

    public func makeSettingsView(context: GnoixModuleContext) -> AnyView? {
        AnyView(MuseRootView(initialPage: .settings))
    }
}

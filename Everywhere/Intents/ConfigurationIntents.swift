//
//  ConfigurationIntents.swift
//  Everywhere
//
//  Created by NodePassProject on 11/25/26.
//

import AppIntents

struct SwitchConfigurationIntent: AppIntent {
    static let title: LocalizedStringResource = "Switch Configuration"
    static let description = IntentDescription(
        "Makes a configuration the active one and selects its core. If the tunnel is running with a different configuration, it reconnects with the new one.",
        categoryName: "Configurations"
    )

    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(
        title: "Configuration",
        description: "The configuration to make active."
    )
    var configuration: ConfigurationEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Switch configuration to \(\.$configuration)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<ConfigurationEntity> & ProvidesDialog {
        let target = try await IntentActions.run {
            try await IntentActions.switchConfiguration(to: configuration)
        }
        return .result(value: ConfigurationEntity(target), dialog: "Switched to \(target.name).")
    }
}

struct SwitchCoreIntent: AppIntent {
    static let title: LocalizedStringResource = "Switch Core"
    static let description = IntentDescription(
        "Selects the proxy core that Everywhere runs: Xray, sing-box, or mihomo. If the tunnel is running, it reconnects with the active configuration of the new core.",
        categoryName: "Configurations"
    )

    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(
        title: "Core",
        description: "The proxy core to use: Xray, sing-box, or mihomo."
    )
    var core: CoreType

    static var parameterSummary: some ParameterSummary {
        Summary("Switch core to \(\.$core)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<CoreType> & ProvidesDialog {
        try await IntentActions.run {
            try await IntentActions.switchCore(to: core)
        }
        return .result(value: core, dialog: "Switched to \(core.displayName).")
    }
}

struct UpdateConfigurationIntent: AppIntent {
    static let title: LocalizedStringResource = "Update Configuration"
    static let description = IntentDescription(
        "Downloads the latest content of a subscribed configuration from its subscription URL. A running tunnel keeps using the previous content until it reconnects.",
        categoryName: "Configurations"
    )

    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(
        title: "Configuration",
        description: "A configuration that was added from a subscription URL.",
        optionsProvider: SubscribedConfigurationOptions()
    )
    var configuration: ConfigurationEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Update \(\.$configuration) from its subscription")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<ConfigurationEntity> & ProvidesDialog {
        let target = try await IntentActions.run {
            let target = try IntentActions.resolve(configuration)
            try await ConfigurationStore.shared.refreshSubscription(target, timeout: 25)
            return target
        }
        return .result(value: ConfigurationEntity(target), dialog: "Updated \(target.name).")
    }
}

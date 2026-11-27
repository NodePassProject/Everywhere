//
//  TunnelIntents.swift
//  Everywhere
//
//  Created by NodePassProject on 11/25/26.
//

import AppIntents
import NetworkExtension
import SwiftUI

struct ConnectTunnelIntent: AppIntent {
    static let title: LocalizedStringResource = "Connect Tunnel"
    static let description = IntentDescription(
        "Starts the Everywhere VPN tunnel and waits until it is connected. Uses the active configuration unless another one is chosen.",
        categoryName: "Tunnel"
    )

    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(
        title: "Configuration",
        description: "The configuration to connect with. Leave empty to use the active configuration."
    )
    var configuration: ConfigurationEntity?

    static var parameterSummary: some ParameterSummary {
        Summary("Connect tunnel") {
            \.$configuration
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<ConfigurationEntity> & ProvidesDialog {
        let used = try await IntentActions.run {
            try await IntentActions.connect(using: configuration)
        }
        return .result(value: ConfigurationEntity(used), dialog: "Connected using \(used.name).")
    }
}

struct DisconnectTunnelIntent: AppIntent {
    static let title: LocalizedStringResource = "Disconnect Tunnel"
    static let description = IntentDescription(
        "Stops the Everywhere VPN tunnel and waits until it is disconnected.",
        categoryName: "Tunnel"
    )

    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try await IntentActions.run {
            try await IntentActions.disconnect()
        }
        return .result(dialog: "The tunnel is disconnected.")
    }
}

struct ToggleTunnelIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle Tunnel"
    static let description = IntentDescription(
        "Disconnects the Everywhere VPN tunnel if it is connected, or connects it with the active configuration if it is not. Returns whether the tunnel is connected afterwards.",
        categoryName: "Tunnel"
    )

    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Bool> & ProvidesDialog {
        let tunnel = TunnelManager.shared
        await tunnel.ensureLoaded()
        if tunnel.status == .connected || tunnel.status == .connecting {
            try await IntentActions.run {
                try await IntentActions.disconnect()
            }
            return .result(value: false, dialog: "The tunnel is disconnected.")
        }
        let used = try await IntentActions.run {
            try await IntentActions.connect(using: nil)
        }
        return .result(value: true, dialog: "Connected using \(used.name).")
    }
}

struct GetTunnelStatusIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Tunnel Status"
    static let description = IntentDescription(
        "Returns whether the Everywhere VPN tunnel is connected, connecting, or disconnected.",
        categoryName: "Tunnel"
    )

    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TunnelStatus> & ProvidesDialog & ShowsSnippetView {
        let tunnel = TunnelManager.shared
        let store = ConfigurationStore.shared
        await tunnel.ensureLoaded()
        let status = TunnelStatus(tunnel.status)
        let running = tunnel.runningConfigurationID.flatMap(store.configuration(id:))
        let shown = running ?? store.active
        let card = TunnelStatusCard(
            status: status,
            configurationName: shown?.name,
            core: shown?.coreType ?? store.selectedCore,
            connectedDate: tunnel.connectedDate
        )
        if status == .connected, let running {
            return .result(value: status, dialog: "Connected using \(running.name).", view: card)
        }
        return .result(value: status, dialog: IntentDialog(status.localizedStringResource), view: card)
    }
}

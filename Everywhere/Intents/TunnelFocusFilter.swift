//
//  TunnelFocusFilter.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import AppIntents
import Foundation

nonisolated enum FocusTunnelAction: String, AppEnum {
    case connect
    case disconnect

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tunnel Action"

    static let caseDisplayRepresentations: [FocusTunnelAction: DisplayRepresentation] = [
        .connect: "Connect",
        .disconnect: "Disconnect",
    ]
}

struct TunnelFocusFilter: SetFocusFilterIntent {
    static let title: LocalizedStringResource = "Set Tunnel"
    static let description = IntentDescription(
        "Connects or disconnects the tunnel, or uses a different configuration, while this Focus is on. Everywhere returns to how it was when the Focus ends."
    )

    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(
        title: "Tunnel",
        description: "Whether to connect or disconnect the tunnel while this Focus is on."
    )
    var tunnel: FocusTunnelAction?

    @Parameter(
        title: "Configuration",
        description: "The configuration to use while this Focus is on."
    )
    var configuration: ConfigurationEntity?

    var displayRepresentation: DisplayRepresentation {
        let subtitle: LocalizedStringResource? = configuration.map { "\($0.name)" }
        switch tunnel {
        case .connect:
            return DisplayRepresentation(title: "Connect Tunnel", subtitle: subtitle)
        case .disconnect:
            return DisplayRepresentation(title: "Disconnect Tunnel", subtitle: subtitle)
        case nil:
            return DisplayRepresentation(
                title: configuration == nil ? "Set Tunnel" : "Switch Configuration",
                subtitle: subtitle
            )
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await IntentActions.run {
            if tunnel == nil, configuration == nil {
                try await FocusBaseline.restore()
            } else {
                await FocusBaseline.captureIfNeeded()
                try await apply()
            }
        }
        return .result()
    }

    @MainActor
    private func apply() async throws {
        let target = try configuration.map(IntentActions.resolve)
        switch tunnel {
        case .connect:
            try await IntentActions.connect(to: target)
        case .disconnect:
            try await IntentActions.disconnect()
            if let target { IntentActions.activate(target) }
        case nil:
            if let target { try await IntentActions.switchConfiguration(to: target) }
        }
    }
}

@MainActor
private enum FocusBaseline {
    private static let key = "focusFilterBaseline"
    private static let connectedKey = "connected"
    private static let configurationKey = "configID"

    static func captureIfNeeded() async {
        let defaults = UserDefaults.standard
        guard defaults.dictionary(forKey: key) == nil else { return }
        let tunnel = TunnelManager.shared
        await tunnel.ensureLoaded()
        var baseline: [String: Any] = [connectedKey: tunnel.status.isOnOrTurningOn]
        if let active = ConfigurationStore.shared.active {
            baseline[configurationKey] = active.id.uuidString
        }
        defaults.set(baseline, forKey: key)
    }

    static func restore() async throws {
        let defaults = UserDefaults.standard
        guard let baseline = defaults.dictionary(forKey: key) else { return }
        defaults.removeObject(forKey: key)

        let previous = (baseline[configurationKey] as? String)
            .flatMap(UUID.init(uuidString:))
            .flatMap(ConfigurationStore.shared.configuration(id:))
        if baseline[connectedKey] as? Bool == true {
            try await IntentActions.connect(to: previous)
        } else {
            try await IntentActions.disconnect()
            if let previous { IntentActions.activate(previous) }
        }
    }
}

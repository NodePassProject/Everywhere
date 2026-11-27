//
//  SetTunnelEnabledIntent.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import AppIntents

struct SetTunnelEnabledIntent: AppIntent {
    static let title: LocalizedStringResource = "Set Tunnel"
    static let description = IntentDescription(
        "Turns the Everywhere VPN tunnel on or off using the active configuration."
    )
    static let isDiscoverable = false

    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(
        title: "Enabled",
        description: "Whether the tunnel should be connected."
    )
    var value: Bool

    init() {}

    init(value: Bool) {
        self.value = value
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await TunnelSwitch.set(value)
        return .result()
    }
}

@available(iOS 18.0, *)
extension SetTunnelEnabledIntent: SetValueIntent {}

//
//  EverywhereShortcuts.swift
//  Everywhere
//
//  Created by NodePassProject on 11/25/26.
//

import AppIntents

struct EverywhereShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ConnectTunnelIntent(),
            phrases: [
                "Connect \(.applicationName)",
                "Start \(.applicationName) tunnel",
                "Turn on \(.applicationName)",
            ],
            shortTitle: "Connect Tunnel",
            systemImageName: "bolt.horizontal.circle.fill"
        )
        AppShortcut(
            intent: DisconnectTunnelIntent(),
            phrases: [
                "Disconnect \(.applicationName)",
                "Stop \(.applicationName) tunnel",
                "Turn off \(.applicationName)",
            ],
            shortTitle: "Disconnect Tunnel",
            systemImageName: "bolt.horizontal.circle"
        )
        AppShortcut(
            intent: ToggleTunnelIntent(),
            phrases: [
                "Toggle \(.applicationName)",
                "Toggle \(.applicationName) tunnel",
            ],
            shortTitle: "Toggle Tunnel",
            systemImageName: "power"
        )
        AppShortcut(
            intent: GetTunnelStatusIntent(),
            phrases: [
                "\(.applicationName) status",
                "Is \(.applicationName) connected",
            ],
            shortTitle: "Tunnel Status",
            systemImageName: "network"
        )
        AppShortcut(
            intent: SwitchConfigurationIntent(),
            phrases: [
                "Switch \(.applicationName) configuration",
                "Switch \(.applicationName) configuration to \(\.$configuration)",
                "Use \(\.$configuration) in \(.applicationName)",
            ],
            shortTitle: "Switch Configuration",
            systemImageName: "doc.text"
        )
        AppShortcut(
            intent: UpdateConfigurationIntent(),
            phrases: [
                "Update \(.applicationName) subscription",
                "Update \(\.$configuration) in \(.applicationName)",
            ],
            shortTitle: "Update Configuration",
            systemImageName: "arrow.clockwise"
        )
        AppShortcut(
            intent: SwitchCoreIntent(),
            phrases: [
                "Switch \(.applicationName) core",
                "Switch \(.applicationName) core to \(\.$core)",
            ],
            shortTitle: "Switch Core",
            systemImageName: "cpu"
        )
        AppShortcut(
            intent: SetOutboundModeIntent(),
            phrases: [
                "Set \(.applicationName) outbound mode",
                "Set \(.applicationName) outbound mode to \(\.$mode)",
                "Switch \(.applicationName) to \(\.$mode) mode",
            ],
            shortTitle: "Outbound Mode",
            systemImageName: "arrow.triangle.branch"
        )
        AppShortcut(
            intent: SelectProxyIntent(),
            phrases: [
                "Select \(.applicationName) proxy",
                "Switch \(.applicationName) proxy",
            ],
            shortTitle: "Select Proxy",
            systemImageName: "point.3.connected.trianglepath.dotted"
        )
    }
}

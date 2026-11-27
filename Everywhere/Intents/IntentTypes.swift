//
//  IntentTypes.swift
//  Everywhere
//
//  Created by NodePassProject on 11/25/26.
//

import AppIntents
import NetworkExtension

// MARK: - Core

nonisolated extension CoreType: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Core"

    static let caseDisplayRepresentations: [CoreType: DisplayRepresentation] = [
        .xray: DisplayRepresentation(title: "Xray", image: .init(named: "xray")),
        .singbox: DisplayRepresentation(title: "sing-box", image: .init(named: "singbox")),
        .mihomo: DisplayRepresentation(title: "mihomo", image: .init(named: "mihomo")),
    ]
}

// MARK: - Tunnel status

nonisolated enum TunnelStatus: String, AppEnum {
    case connected
    case connecting
    case disconnected
    case disconnecting
    case reconnecting
    case notConfigured

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tunnel Status"

    static let caseDisplayRepresentations: [TunnelStatus: DisplayRepresentation] = [
        .connected: "Connected",
        .connecting: "Connecting",
        .disconnected: "Disconnected",
        .disconnecting: "Disconnecting",
        .reconnecting: "Reconnecting",
        .notConfigured: "Not Configured",
    ]

    init(_ status: NEVPNStatus) {
        switch status {
        case .connected: self = .connected
        case .connecting: self = .connecting
        case .disconnecting: self = .disconnecting
        case .reasserting: self = .reconnecting
        case .disconnected: self = .disconnected
        case .invalid: self = .notConfigured
        @unknown default: self = .disconnected
        }
    }
}

// MARK: - Errors

nonisolated enum EverywhereIntentError: Error, CustomLocalizedStringResourceConvertible {
    case noActiveConfiguration
    case configurationNotFound
    case tunnelNotInstalled
    case noConfiguration(for: CoreType)
    case tunnelNotConnected
    case dashboardDisabled
    case unavailable(on: CoreType)
    case outboundModeUnavailable
    case proxyGroupNotFound(String)
    case proxyGroupNotSelectable(String)
    case proxyNotFound(String, group: String)
    case underlying(String)

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .noActiveConfiguration:
            return "No configuration is active."
        case .configurationNotFound:
            return "The configuration no longer exists."
        case .tunnelNotInstalled:
            return "Open Everywhere and turn on the tunnel once to install the VPN configuration."
        case .noConfiguration(let core):
            return "There is no active \(core.displayName) configuration."
        case .tunnelNotConnected:
            return "The tunnel is not connected."
        case .dashboardDisabled:
            return "Turn on Dashboard in Everywhere to control the running core."
        case .unavailable(let core):
            return "Unavailable on \(core.displayName)"
        case .outboundModeUnavailable:
            return "The running configuration does not offer this outbound mode."
        case .proxyGroupNotFound(let name):
            return "There is no proxy group named \(name)."
        case .proxyGroupNotSelectable(let name):
            return "The proxy in \(name) cannot be chosen manually."
        case .proxyNotFound(let name, let group):
            return "\(group) has no proxy named \(name)."
        case .underlying(let message):
            return "\(message)"
        }
    }
}

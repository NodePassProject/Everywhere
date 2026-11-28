//
//  SettingsView.swift
//  Everywhere
//
//  Created by NodePassProject on 5/2/26.
//

import SwiftUI

struct SettingsView: View {
    @Bindable private var appState = AppState.shared
    private let tunnel = TunnelManager.shared

    /// The policy page in the language the app is running in.
    private static var privacyPolicyURL: URL {
        let locale = switch Bundle.main.preferredLocalizations.first {
        case "zh-Hans": "/zh"
        case "ru": "/ru"
        default: ""
        }
        return URL(string: "https://core-tutorial.everywhere-proxy.com\(locale)/everywhere/privacy/")!
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("VPN") {
                    Toggle(isOn: $appState.alwaysOnEnabled) {
                        Label("Always On", systemImage: "bolt")
                    }
                    .disabled(tunnel.pendingReconnect)
                    NavigationLink {
                        TunnelSettingsView()
                    } label: {
                        Label("Tunnel", systemImage: "shield")
                    }
                    NavigationLink {
                        DashboardSettingsView(core: nil)
                    } label: {
                        Label("Dashboard", systemImage: "speedometer")
                    }
                }

                Section("IO") {
                    NavigationLink {
                        ResourcesView()
                    } label: {
                        Label("Resources", systemImage: "folder")
                    }
                }
                
                Section("About") {
                    Link(destination: URL(string: "https://core-tutorial.everywhere-proxy.com")!) {
                        HStack {
                            Label("Core Tutorial", systemImage: "book")
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.footnote.bold())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Link(destination: URL(string: "https://t.me/everywhere_proxy")!) {
                        HStack {
                            Label {
                                Text("Join Telegram Group")
                            } icon: {
                                Image("TelegramSymbol")
                                    .interpolation(.high)
                                    .renderingMode(.template)
                                    .resizable()
                                    .scaledToFit()
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.footnote.bold())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Link(destination: Self.privacyPolicyURL) {
                        HStack {
                            Label("Privacy Policy", systemImage: "hand.raised")
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.footnote.bold())
                                .foregroundStyle(.secondary)
                        }
                    }
                    NavigationLink {
                        AcknowledgementView()
                    } label: {
                        Label("Acknowledgements", systemImage: "heart")
                    }
                }
            }
            .navigationTitle("Settings")
            .onChange(of: appState.alwaysOnEnabled) { _, newValue in
                Task { await tunnel.applyAlwaysOn(newValue) }
            }
        }
    }
}

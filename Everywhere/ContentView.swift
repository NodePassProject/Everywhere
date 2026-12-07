//
//  ContentView.swift
//  Everywhere
//
//  Created by NodePassProject on 5/2/26.
//

import SwiftUI

struct ContentView: View {
    private let tunnel = TunnelManager.shared
    private let store = ConfigurationStore.shared
    private let appState = AppState.shared
    @Bindable private var router = AppRouter.shared
    @Environment(\.scenePhase) private var scenePhase

    private var showsDashboard: Bool {
        tunnel.coreRunning && appState.dashboardEnabled && !appState.dashboardHidden
    }

    var body: some View {
        ZStack {
            if showsDashboard {
                DashboardView(core: store.selectedCore, configID: store.active?.id)
            } else {
                TabView(selection: $router.tab) {
                    HomeView()
                        .tabItem { Label("Home", systemImage: "house.fill") }
                        .tag(AppRouter.Tab.home)

                    SettingsView()
                        .tabItem { Label("Settings", systemImage: "gearshape") }
                        .tag(AppRouter.Tab.settings)
                }
            }
        }
        .animation(.default, value: showsDashboard)
        .onChange(of: tunnel.coreRunning) { _, running in
            if !running { appState.dashboardHidden = false }
        }
        .task { await tunnel.checkStartFailure() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await tunnel.checkStartFailure() } }
        }
    }
}

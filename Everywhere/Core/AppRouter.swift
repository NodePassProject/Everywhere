//
//  AppRouter.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import Combine
import Foundation

enum HomeRoute: Hashable {
    case configurations
    case editor(UUID)
}

final class AppRouter: ObservableObject {
    static let shared = AppRouter()

    enum Tab: Hashable {
        case home
        case settings
    }

    @Published var tab: Tab = .home
    @Published var homePath: [HomeRoute] = []

    private init() {}

    func open(_ configuration: Configuration) {
        // The dashboard covers the tabs while the core is running.
        AppState.shared.dashboardHidden = true
        tab = .home
        let editor = HomeRoute.editor(configuration.id)
        homePath = configuration.coreType == ConfigurationStore.shared.selectedCore
            ? [.configurations, editor]
            : [editor]
    }
}

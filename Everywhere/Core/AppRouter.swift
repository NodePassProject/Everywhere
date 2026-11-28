//
//  AppRouter.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import Foundation
import Observation

enum HomeRoute: Hashable {
    case configurations
    case editor(UUID)
}

@Observable
final class AppRouter {
    static let shared = AppRouter()

    enum Tab: Hashable {
        case home
        case settings
    }

    var tab: Tab = .home
    var homePath: [HomeRoute] = []

    private init() {}

    func open(_ configuration: Configuration) {
        AppState.shared.dashboardHidden = true
        tab = .home
        let editor = HomeRoute.editor(configuration.id)
        homePath = configuration.coreType == ConfigurationStore.shared.selectedCore
            ? [.configurations, editor]
            : [editor]
    }
}

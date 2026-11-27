//
//  OpenConfigurationIntent.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import AppIntents

@available(iOS 27.0, *)
@AppIntent(schema: .system.open)
struct OpenConfigurationIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Configuration"
    static let description = IntentDescription(
        "Opens a configuration in Everywhere so you can view or edit its content.",
        categoryName: "Configurations"
    )
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    var target: ConfigurationEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$target)")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        try IntentActions.open(target)
        return .result()
    }
}

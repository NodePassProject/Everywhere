//
//  CoreControlIntents.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import AppIntents

nonisolated enum OutboundMode: String, AppEnum {
    case rule
    case global
    case direct

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Outbound Mode"

    static let caseDisplayRepresentations: [OutboundMode: DisplayRepresentation] = [
        .rule: "Rule",
        .global: "Global",
        .direct: "Direct",
    ]
}

struct SetOutboundModeIntent: AppIntent {
    static let title: LocalizedStringResource = "Set Outbound Mode"
    static let description = IntentDescription(
        "Changes how the running core routes traffic: by its rules, everything through the proxy, or everything direct. Works with sing-box and mihomo while the tunnel is connected.",
        categoryName: "Dashboard"
    )

    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(
        title: "Mode",
        description: "Rule follows the configuration's routing rules, Global sends everything through the proxy, and Direct sends nothing through it.",
        requestValueDialog: "Which outbound mode?"
    )
    var mode: OutboundMode

    static var parameterSummary: some ParameterSummary {
        Summary("Set outbound mode to \(\.$mode)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<OutboundMode> & ProvidesDialog {
        try await IntentActions.run {
            try await CoreControl.setOutboundMode(mode)
        }
        return .result(value: mode, dialog: "Outbound mode is now \(mode.localizedStringResource).")
    }
}

struct SelectProxyIntent: AppIntent {
    static let title: LocalizedStringResource = "Select Proxy"
    static let description = IntentDescription(
        "Chooses which proxy a proxy group of the running core uses. Works while the tunnel is connected.",
        categoryName: "Dashboard"
    )

    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(
        title: "Group",
        description: "The name of the proxy group to change.",
        optionsProvider: ProxyGroupOptions()
    )
    var group: String?

    @Parameter(
        title: "Proxy",
        description: "The name of the proxy, or nested group, that the group should use.",
        optionsProvider: ProxyMemberOptions()
    )
    var proxy: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Select \(\.$proxy) in \(\.$group)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let groupName: String
        if let group {
            groupName = group
        } else {
            let names = try await IntentActions.run {
                try await CoreControl.selectableGroups().map(\.name)
            }
            groupName = try await $group.requestDisambiguation(among: names, dialog: "Which proxy group?")
        }
        let target = try await IntentActions.run {
            try await CoreControl.selectableGroup(named: groupName)
        }

        let proxyName: String
        if let proxy {
            proxyName = proxy
        } else {
            proxyName = try await $proxy.requestDisambiguation(
                among: target.members,
                dialog: "Which proxy should \(target.name) use?"
            )
        }
        let selected = try await IntentActions.run {
            try await CoreControl.select(proxyName, in: target)
        }
        return .result(value: selected, dialog: "\(target.name) now uses \(selected).")
    }
}

struct ProxyGroupOptions: DynamicOptionsProvider {
    @MainActor
    func results() async throws -> [String] {
        try await IntentActions.run {
            try await CoreControl.selectableGroups().map(\.name)
        }
    }
}

struct ProxyMemberOptions: DynamicOptionsProvider {
    @IntentParameterDependency<SelectProxyIntent>(\.$group)
    var intent

    @MainActor
    func results() async throws -> [String] {
        guard let group = intent?.group else { return [] }
        return try await IntentActions.run {
            try await CoreControl.selectableGroups().first { $0.name == group }?.members ?? []
        }
    }
}

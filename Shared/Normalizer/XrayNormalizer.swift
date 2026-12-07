//
//  XrayNormalizer.swift
//  Everywhere
//
//  Created by NodePassProject on 5/24/26.
//

import Foundation

enum XrayNormalizer: JSONCoreNormalizer {
    private static let logFloor = "warning"
    private static let logOrder = ["debug", "info", "warning", "error", "none"]
    
    static func normalize(_ content: String, tunnel: TunnelNetworkSettings, dashboard: DashboardAccess?) throws -> String {
        var root = try parseJSONObject(content)
        var inbounds = (root["inbounds"] as? [[String: Any]]) ?? []
        if let first = inbounds.firstIndex(where: { isTunInbound($0, typeKey: "protocol") }) {
            var patched = inbounds[first]
            patched["protocol"] = "tun"
            patched["tag"] = everywhereTag
            var settings = (patched["settings"] as? [String: Any]) ?? [:]
            setValue("utun", forKey: "name", in: &settings)
            setValue(tunnel.mtu, forKey: "mtu", in: &settings)
            patched["settings"] = settings
            inbounds[first] = patched
            removeOtherTunInbounds(&inbounds, keep: first, typeKey: "protocol")
        } else {
            inbounds.append([
                "tag": everywhereTag,
                "protocol": "tun",
                "settings": [
                    "name": "utun",
                    "mtu": tunnel.mtu,
                ],
            ])
        }
        root["inbounds"] = inbounds
        root["log"] = cappedLog(root["log"] as? [String: Any])
        if dashboard != nil { enableOutboundStats(&root) }
        return try serializeJSON(root)
    }

    private static func enableOutboundStats(_ root: inout [String: Any]) {
        if !(root["stats"] is [String: Any]) { root["stats"] = [String: Any]() }
        var policy = (root["policy"] as? [String: Any]) ?? [:]
        var system = (policy["system"] as? [String: Any]) ?? [:]
        system["statsOutboundUplink"] = true
        system["statsOutboundDownlink"] = true
        policy["system"] = system
        root["policy"] = policy
    }
    
    private static func cappedLog(_ existing: [String: Any]?) -> [String: Any] {
        var log = existing ?? [:]
        let level = value(forKey: "logLevel", in: log) as? String
        setValue(cappedLevel(level, order: logOrder, floor: logFloor), forKey: "logLevel", in: &log)
        if let access = log["access"] as? String, isLogFilePath(access) { log["access"] = "" }
        if let error = log["error"] as? String, isLogFilePath(error) { log["error"] = "" }
        return log
    }

    // Xray matches JSON keys in any letter case, and `logLevel` and `mtu` have
    // both been spelled differently (`loglevel`, `MTU`). Two spellings of one
    // key in the same object would leave the result to key order.
    private static func value(forKey key: String, in object: [String: Any]) -> Any? {
        if let exact = object[key] { return exact }
        return object.first { $0.key.caseInsensitiveCompare(key) == .orderedSame }?.value
    }

    private static func setValue(_ value: Any, forKey key: String, in object: inout [String: Any]) {
        for existing in object.keys where existing.caseInsensitiveCompare(key) == .orderedSame {
            object.removeValue(forKey: existing)
        }
        object[key] = value
    }
}

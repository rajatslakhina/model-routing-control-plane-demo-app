import RoutingPlane
import RoutingPlaneUI
import SwiftUI

/// The routing table compiled into this build: the app's cold-start, last-known-good copy.
///
/// It is the table an app could have shipped in October 2026. It still names `claude-sonnet-4-5` and
/// Opus 4.8 fast mode, both gone after 30 Nov, which is exactly what the replay screen exercises.
/// Model IDs here are sample data; in production the routing service decides them.
enum AppRouting {
    static let bakedIn = RoutingTable(version: 1, refreshAfterSeconds: 3_600, routes: [
        TierRoute(tier: "chat.fast", candidates: [
            ModelBinding(id: "fast-sonnet45", model: "claude-sonnet-4-5", promptTemplateVersion: 2, maxOutputTokens: 1_024),
            ModelBinding(id: "fast-haiku45", model: "claude-haiku-4-5", promptTemplateVersion: 2, maxOutputTokens: 1_024),
        ]),
        TierRoute(tier: "reasoning.deep", candidates: [
            ModelBinding(id: "deep-opus48-fast", model: "claude-opus-4-8", parameters: ["speed": "fast"],
                         promptTemplateVersion: 2, maxOutputTokens: 8_192),
            ModelBinding(id: "deep-opus48", model: "claude-opus-4-8", promptTemplateVersion: 2, maxOutputTokens: 8_192),
        ]),
    ])

    /// The version rollout rules compare against, read from the bundle (MARKETING_VERSION is 1.4.0).
    static var appVersion: AppVersion {
        let marketing = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        return marketing.flatMap(AppVersion.init) ?? AppVersion(1, 4)
    }

    /// A real app generates a random install ID once and stores it. The demo fixes it so the rollout
    /// screen is reproducible: this ID lands in bucket 68 for the 10% canary, so the canary is skipped.
    static let installID = "demo-install-0002"
}

@main
struct RoutingPlaneDemoApp: App {
    var body: some Scene {
        WindowGroup {
            RoutingPlaneDemoView(
                bakedIn: AppRouting.bakedIn,
                context: ClientContext(appVersion: AppRouting.appVersion, installID: AppRouting.installID),
                initialScreen: Self.initialScreen
            )
        }
    }

    /// `-screen replay|table|pinning` picks the first tab (used for headless Simulator runs).
    private static var initialScreen: RoutingPlaneDemoModel.Screen {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "-screen"), arguments.indices.contains(flag + 1),
              let screen = RoutingPlaneDemoModel.Screen(rawValue: arguments[flag + 1]) else {
            return .replay
        }
        return screen
    }
}

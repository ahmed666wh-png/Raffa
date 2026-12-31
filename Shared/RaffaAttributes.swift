import ActivityKit
import AppIntents
import Foundation

struct RaffaAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var phase: Int
        var total: Int = 0
        var caption: String = "رفّة مخصوص ليك"
    }
    let event: String
}

struct SendRaffa: LiveActivityIntent {
    static var title: LocalizedStringResource = "ابعت رفّة"
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        #if RAFFA_HOST
        let app = RaffaModel.shared
        await app.run("send")
        let response = app.message
        return .result(dialog: "\(response)")
        #else
        return .result(dialog: "افتح رفّة على الآيفون")
        #endif
    }
}

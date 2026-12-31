import SwiftUI
import ActivityKit
import AVFoundation
import UIKit

import CryptoKit

struct Verse: Decodable {
    let stamp: Int
    let text: String
    init(from decoder: Decoder) throws {
        var pair = try decoder.unkeyedContainer()
        stamp = try pair.decode(Int.self)
        text = try pair.decode(String.self)
    }
}
struct StateReply: Decodable {
    var paired: Bool?
    var code: String?
    var stamp: Int?
    var error: String?
    var total: Int?
    var verses: [Verse]?
    var sentVerse: String?
    var delivery: String?
    var portraitId: String?
    var image: String?
}

@MainActor
final class RaffaModel: ObservableObject {
    static let shared = RaffaModel()
    @Published var paired = false
    @Published var pin = ""
    @Published var message = ""
    @Published var flight = 0
    @Published var count = 0
    @Published var poem = ""
    @Published var waves: [UUID] = []
    @Published var portrait: UIImage?
    private var pictureID = ""
    private var players: [UUID: AVAudioPlayer] = [:]
    private var tail: Task<Void,Never>?
    private let id: String
    private let host = Bundle.main.object(forInfoDictionaryKey: "ServerHost") as? String ?? ""
    var configured: Bool { !host.isEmpty }
    init() {
        let key = "device"
        let seed = UserDefaults.standard.string(forKey: key) ?? UUID().uuidString + UUID().uuidString
        id = seed.count == 43 ? seed : Data(SHA256.hash(data:Data(seed.utf8))).base64EncodedString().replacingOccurrences(of:"+",with:"-").replacingOccurrences(of:"/",with:"_").replacingOccurrences(of:"=",with:"")
        UserDefaults.standard.set(id, forKey: key)
    }
    func play() {
        let uid = UUID()
        flight += 1
        waves.append(uid)
        if let file = Bundle.main.url(forResource:"bells",withExtension:"wav"),
           let voice = try? AVAudioPlayer(contentsOf:file) {
            players[uid] = voice
            voice.volume = 0.65
            voice.play()
        }
        UIImpactFeedbackGenerator(style:.soft).impactOccurred()
        Task {
            try? await Task.sleep(for:.seconds(6))
            players.removeValue(forKey:uid)
            waves.removeAll { $0 == uid }
            flight = waves.count
        }
    }
    func pinActivity() async {
        guard paired, ActivityAuthorizationInfo().areActivitiesEnabled else {
            message = "اربط الجهازين وفعّل الأنشطة المباشرة"; return
        }
        let content = ActivityContent<RaffaAttributes.ContentState>(state:.init(phase:count,total:count,caption:"رفّاتنا"),staleDate:nil)
        do {
            if let existing = Activity<RaffaAttributes>.activities.first(where: { $0.attributes.event == "pair" }) {
                await existing.update(content)
            } else {
                _ = try Activity<RaffaAttributes>.request(attributes:.init(event:"pair"),content:content,pushType:nil)
            }
            message = "بطاقة القلب جاهزة على شاشة القفل"
        } catch { message = error.localizedDescription }
    }
    func refreshCard() async {
        for item in Activity<RaffaAttributes>.activities where item.attributes.event == "pair" {
            if !paired { await item.end(nil,dismissalPolicy:.immediate); continue }
            if item.content.state.total != count {
                await item.update(.init(state:.init(phase:count,total:count,caption:"رفّاتنا"),staleDate:nil))
            }
        }
    }
    func request(_ route: String, _ args: [String:String] = [:]) async -> StateReply? {
        guard configured, let url = URL(string:"https://" + host + "/api/" + route) else { return nil }
        do {
            var req = URLRequest(url: url, timeoutInterval: 12)
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField:"Content-Type")
            req.httpBody = try JSONEncoder().encode(args.merging(["token":id,"seenPortrait":pictureID,"since":String(UserDefaults.standard.integer(forKey:"last"))]) { _, new in new })
            let (data, _) = try await URLSession.shared.data(for:req)
            let reply = try JSONDecoder().decode(StateReply.self, from:data)
            if let e = reply.error { message = e; return nil }
            return reply
        } catch { message = "تعذّر الاتصال بالسيرفر"; return nil }
    }
    private var pending = 0
    func run(_ route: String, code: String = "") async {
        if route == "status" && pending > 0 { return }
        pending += 1
        let previous = tail
        let current = Task { @MainActor in
            await previous?.value
            await self.process(route, code: code)
        }
        tail = current
        await current.value
        pending -= 1
        if pending == 0 { tail = nil }
    }
    private func process(_ route: String, code: String) async {
        guard let r = await request(route, ["code":code]) else { return }
        paired = r.paired == true
        pin = r.code ?? ""
        if route != "status" { message = "" }
        count = r.total ?? 0
        if !paired {
            portrait = nil; pictureID = ""; poem = ""
            UserDefaults.standard.removeObject(forKey:"last")
            if route == "send" { message = "اربط التليفونين أولًا" }
        } else if let key = r.portraitId, key != pictureID {
            pictureID = key
            portrait = nil
            if let content = r.image?.split(separator:",").last, let bytes = Data(base64Encoded:String(content)) { portrait = UIImage(data:bytes) }
        }
        if paired && route == "send" {
            if let verse = r.sentVerse { poem = verse }
            message = r.delivery == "off" ? "اتبعَتت، الإشعارات مقفولة عند الطرف التاني" : "اتبعَتت رفّة ♡" }
        await refreshCard()
        if UIApplication.shared.applicationState == .active, let stamp = r.stamp, stamp > UserDefaults.standard.integer(forKey:"last") {
            let entries = (r.verses ?? []).filter { $0.stamp >= stamp - 8000 }
            UserDefaults.standard.set(stamp, forKey:"last")
            poem = entries.first?.text ?? ""
            play()
            for i in 1..<max(1, entries.count) {
                Task {
                    try? await Task.sleep(for:.milliseconds(i*360))
                    if paired && UIApplication.shared.applicationState == .active { poem = entries[i].text; play() }
                }
            }
        }
    }
    func demo() async {
        play()
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { message = "فعّل الأنشطة المباشرة من الإعدادات"; return }
        do {
            let a = try Activity<RaffaAttributes>.request(attributes: .init(event:"demo"),
                content: .init(state:.init(phase:0), staleDate:Date().addingTimeInterval(20)), pushType:nil)
            message = "اقفل الشاشة دلوقتي عشان تشوف التجربة"
            let bg = UIApplication.shared.beginBackgroundTask(expirationHandler:nil)
            for i in 1...3 {
                try? await Task.sleep(for:.seconds(3))
                await a.update(.init(state:.init(phase:i), staleDate:nil))
            }
            try? await Task.sleep(for:.seconds(4))
            await a.end(nil, dismissalPolicy:.immediate)
            if bg != .invalid { UIApplication.shared.endBackgroundTask(bg) }
        } catch { message = error.localizedDescription }
    }
}

@main
struct RaffaApp: App {
    var body: some Scene { WindowGroup { Home().environment(\.layoutDirection, .rightToLeft) } }
}

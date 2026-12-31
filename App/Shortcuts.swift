import AppIntents
struct RaffaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: SendRaffa(), phrases: ["ابعت \(.applicationName)"], shortTitle: "ابعت رفّة", systemImageName: "heart.fill")
    }
}

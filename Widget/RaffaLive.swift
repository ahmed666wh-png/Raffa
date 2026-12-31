import AppIntents
import SwiftUI
import WidgetKit
import ActivityKit

struct Flight: View {
    let phase: Int
    var body: some View {
        HStack {
            ForEach(0..<5, id: \.self) { i in
                Text("🦋").font(.title2)
                    .rotationEffect(.degrees((phase+i)%2 == 0 ? -22 : 22))
                    .offset(y: (phase+i)%2 == 0 ? -7 : 7)
                    .animation(.easeInOut(duration: 1.4), value: phase)
            }
        }.frame(height: 52)
    }
}

@main
struct RaffaLive: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RaffaAttributes.self) { context in
            HStack {
                if context.attributes.event == "pair" {
                    Button(intent: SendRaffa()) {
                        Image(systemName:"heart.fill").font(.title).foregroundStyle(.white).padding(8)
                    }.tint(.pink).buttonStyle(.borderedProminent)
                }
                Text("🎅🏻").font(.largeTitle)
                Spacer()
                VStack(alignment: .trailing) {
                    Text(context.attributes.event == "pair" ? "رفّاتنا  \(context.state.total)" : context.state.caption).font(.headline)
                    Flight(phase: context.state.phase)
                }
            }.padding().foregroundStyle(.white)
                .activityBackgroundTint(Color(red: 0.05, green: 0.12, blue: 0.23))
        } dynamicIsland: { ctx in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Text("🎅🏻").font(.largeTitle) }
                DynamicIslandExpandedRegion(.trailing) { Text("♡ \(ctx.state.total)").bold() }
                DynamicIslandExpandedRegion(.bottom) { Flight(phase: ctx.state.phase) }
            } compactLeading: { Text("🎅🏻") }
              compactTrailing: { Text("🦋") }
              minimal: { Text("🦋") }
        }
    }
}

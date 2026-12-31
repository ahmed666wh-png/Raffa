import UIKit
import SwiftUI

struct Home: View {
    @ObservedObject private var link = RaffaModel.shared
    @Environment(\.scenePhase) private var phase
    @State private var code = ""
    @State private var disconnect = false
    var body: some View {
        ZStack {
            LinearGradient(colors:[Color(red:0.03,green:0.08,blue:0.19),.indigo,.black], startPoint:.topLeading, endPoint:.bottomTrailing).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 22) {
                    Text("✦   رفّة   ✦").font(.largeTitle.bold()).foregroundStyle(.yellow)
                    ZStack {
                        Image("globe").resizable().scaledToFit().shadow(radius:12)
                        if link.flight > 0 { Text("🎅🏻").font(.system(size: 97)).contentTransition(.opacity) }
                    }.frame(width:226,height:226)
                    Text(link.paired ? "بينكم ضغطة واحدة" : "مفاجأة على شاشة اللي بتحبّه").font(.title3.bold())
                    if !link.configured {
                        Text("وضع التجربة المحلية • السيرفر لسه مش مربوط")
                    } else if link.paired {
                        Text("رفّاتنا ♥  \(link.count)").bold().foregroundStyle(.pink)
                        if !link.poem.isEmpty { Text(link.poem).multilineTextAlignment(.center).foregroundStyle(.yellow) }
                        Button("ابعت رفّة ♡") { Task { await link.run("send") } }.buttonStyle(.borderedProminent).tint(.pink)
                        Text("سيب رفّة مفتوح على الجهازين للاستقبال المباشر. لو قفلته هتشوف آخر رفّة لما تفتحه.").font(.footnote).multilineTextAlignment(.center)
                        Button("حطّ القلب على شاشة القفل") { Task { await link.pinActivity() } }
                        Button("فك الربط") { disconnect = true }.font(.footnote)
                    } else if !link.pin.isEmpty {
                        Text(link.pin).font(.largeTitle.monospacedDigit().bold())
                        Text("اكتب الكود على الجهاز التاني خلال ١٠ دقايق")
                        Button("إلغاء الكود") { Task { await link.run("leave") } }
                    } else {
                        Button("طلّع كود الربط") { Task { await link.run("create") } }.buttonStyle(.borderedProminent).tint(.pink)
                        TextField("كود الجهاز التاني", text:$code).keyboardType(.numberPad).multilineTextAlignment(.center).padding().background(.white.opacity(0.12),in:Capsule())
                        Button("اربط الجهازين") {
                            let digits = code.compactMap { $0.wholeNumberValue }.map { String($0) }.joined()
                            Task { await link.run("join",code:digits) }
                        }
                    }
                    Button("جرّب محليًا على شاشة القفل") { Task { await link.demo() } }.buttonStyle(.bordered).disabled(link.flight > 0)
                    Text(link.message).font(.callout).multilineTextAlignment(.center)
                }.padding(24).frame(maxWidth:500).frame(maxWidth:.infinity)
            }.scrollDismissesKeyboard(.immediately)
            ForEach(link.waves,id: \.self) { _ in Butterflies(portrait:link.portrait).allowsHitTesting(false) }
        }.preferredColorScheme(.dark).tint(.white).controlSize(.large)
        .confirmationDialog("فك الربط بين الجهازين؟", isPresented:$disconnect) {
            Button("فك الربط",role:.destructive) { Task { await link.run("leave") } }
        }.task(id:phase) {
            guard phase == .active, link.configured else { return }
            while !Task.isCancelled {
                await link.run("status")
                do { try await Task.sleep(for:.milliseconds(1500)) } catch { break }
            }
        }
    }
}

struct Butterflies: View {
    let portrait: UIImage?
    @State private var begin = Date()
    var body: some View {
        TimelineView(.animation) { time in
            Canvas { canvas, size in
                let elapsed = time.date.timeIntervalSince(begin)
                for i in 0..<21 {
                    let n = Double(i)
                    let t = (elapsed - n * 0.09) / 4.1
                    guard t >= 0, t <= 1 else { continue }
                    let x = size.width * (0.12 + 0.76 * Double(i*7 % 23)/23) + 36 * sin(9*t+n)
                    var c = canvas
                    c.translateBy(x:x,y:size.height * (1.1-1.24*t))
                    c.rotate(by:.radians(0.4 * cos(9*t+n)))
                    if i % 4 == 0, let image = portrait {
                        let rect = CGRect(x:-32,y:-32,width:64,height:64)
                        c.clip(to:Path(ellipseIn:rect))
                        c.draw(Image(uiImage:image),in:rect)
                        continue
                    }
                    if i % 3 == 0 {
                        let circle = Path(ellipseIn:CGRect(x:-20,y:-20,width:40,height:40))
                        c.stroke(circle,with:.linearGradient(Gradient(colors:[.white,.cyan,.pink,.white]),startPoint:CGPoint(x:-15,y:-15),endPoint:CGPoint(x:15,y:15)),lineWidth:1.5)
                        c.fill(Path(ellipseIn:CGRect(x:-11,y:-13,width:6,height:4)),with:.color(.white))
                        continue
                    }
                    c.scaleBy(x:0.35 + 0.65 * abs(cos(12*elapsed+n)),y:1)
                    c.draw(Text("🦋").font(.system(size:22+Double(i%4)*7)),at:.zero)
                }
            }
        }.ignoresSafeArea()
    }
}

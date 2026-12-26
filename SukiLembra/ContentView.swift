import SwiftUI
import UIKit

// MARK: - Perlin ASCII background (spec 2.2: 2-5%, onda 25-40s)
struct PerlinBackground: View {
    @AppStorage("asciiBG") var enabled = true
    @AppStorage("asciiAnim") var animated = true
    var body: some View {
        GeometryReader { geo in
            if enabled {
                TimelineView(.animation(minimumInterval: animated ? 1.0/24.0 : 3600)) { tl in
                    Canvas { ctx, size in
                        let t = animated ? tl.date.timeIntervalSinceReferenceDate / 32.0 : 0
                        let ramp: [Character] = [" ",".","·",":",";","+","=","-","*","#","%","@"]
                        let cell: CGFloat = 11
                        let cols = Int(size.width/cell), rows = Int(size.height/cell)
                        for y in 0..<rows { for x in 0..<cols {
                            let n = fbm(Double(x)*0.055 + t, Double(y)*0.055 - t*0.6)
                            let v = min(1, max(0, (n-0.32)*1.9))
                            if v < 0.06 { continue }
                            let ch = String(ramp[min(ramp.count-1, Int(v*Double(ramp.count)))])
                            let a = 0.02 + v*0.035
                            ctx.draw(Text(ch).font(.system(size: 9, design: .monospaced))
                                .foregroundColor(Color(hex:"#777777").opacity(a)),
                                at: CGPoint(x: CGFloat(x)*cell+5, y: CGFloat(y)*cell+5))
                        } }
                    }
                }
            }
        }.ignoresSafeArea().allowsHitTesting(false)
    }
    func hash(_ x: Int, _ y: Int) -> Double {
        var h = UInt64(bitPattern: Int64(x &* 374761393 &+ y &* 668265263))
        h = (h ^ (h >> 13)) &* 1274126177
        return Double((h ^ (h >> 16)) & 0xFFFF) / 65535.0
    }
    func noise(_ x: Double, _ y: Double) -> Double {
        let xi = Int(floor(x)), yi = Int(floor(y))
        let xf = x-Double(xi), yf = y-Double(yi)
        let u = xf*xf*(3-2*xf), v = yf*yf*(3-2*yf)
        return hash(xi,yi)*(1-u)*(1-v) + hash(xi+1,yi)*u*(1-v) + hash(xi,yi+1)*(1-u)*v + hash(xi+1,yi+1)*u*v
    }
    func fbm(_ x: Double, _ y: Double) -> Double {
        var s = 0.0, amp = 0.55, fx = x, fy = y
        for _ in 0..<4 { s += amp*noise(fx,fy); fx *= 2.03; fy *= 2.03; amp *= 0.5 }
        return s
    }
}

// MARK: - Shape-based ASCII icons (Alex Harri: 6 regioes, vetor de forma)
enum ASCIIKind { case home, plus, gear }
struct ASCIIIcon: View {
    let kind: ASCIIKind
    var active: Bool
    var color: Color
    // vetores de forma (6 amostras) aproximados por glifo
    static let glyphs: [(Character,[Double])] = [
        (" ",[0,0,0,0,0,0]), (".",[0,0,0,0,0.7,0]), (":",[0,0.7,0,0,0.7,0]),
        ("-",[0,0,0.8,0.8,0,0]), ("=",[0.8,0.8,0,0,0.8,0.8]),
        ("+",[0.2,0.9,0.9,0.9,0.2,0.9]), ("*",[0.7,0.7,0.7,0.7,0.7,0.7]),
        ("#",[0.9,0.9,0.9,0.9,0.9,0.9]), ("%",[0.9,0.4,0.7,0.7,0.4,0.9]),
        ("@",[1,1,1,1,1,1]), ("M",[1,0.3,1,1,0.3,1]), ("W",[1,0.3,1,0.3,1,1]),
        ("X",[0.9,0.2,0.9,0.9,0.2,0.9]), ("|",[0.3,0.9,0.3,0.3,0.9,0.3]),
        ("/",[0,0.8,0.8,0.8,0.8,0]), ("\\",[0.8,0.8,0,0,0.8,0.8]),
    ]
    func mask(_ kind: ASCIIKind, _ x: Double, _ y: Double, _ t: Double) -> Double {
        // x,y em -1...1 ; retorna ocupacao 0...1 (SDF suave)
        func seg(_ px: Double,_ py: Double,_ ax: Double,_ ay: Double,_ bx: Double,_ by: Double) -> Double {
            let dx = bx-ax, dy = by-ay
            let h = min(1,max(0,((px-ax)*dx+(py-ay)*dy)/max(0.0001,dx*dx+dy*dy)))
            let ex = px-(ax+dx*h), ey = py-(ay+dy*h)
            return sqrt(ex*ex+ey*ey)
        }
        func stroke(_ d: Double, _ w: Double) -> Double { min(1,max(0,(w-d)/0.16+0.5)) }
        switch kind {
        case .plus:
            let s = 1.0 + 0.10*sin(t*2.2)
            return max(stroke(seg(x,y,0,-0.72*s,0,0.72*s),0.17),
                       stroke(seg(x,y,-0.72*s,0,0.72*s,0),0.17))
        case .home:
            let build = active ? min(1, 0.4+0.6*abs(sin(t*0.8))) : 1.0
            let roof = min(stroke(seg(x,y,-0.78,-0.05,0,-0.78),0.15),
                           stroke(seg(x,y,0,-0.78,0.78,-0.05),0.15))
            let walls = max(stroke(seg(x,y,-0.55,-0.05,-0.55,0.72),0.15),
                            stroke(seg(x,y,0.55,-0.05,0.55,0.72),0.15))
            let floor = stroke(seg(x,y,-0.55,0.72,0.55,0.72),0.15)
            let door = stroke(seg(x,y,0,0.72,0,0.25),0.13)
            let m = max(max(roof,walls),max(floor,door))
            return y < 0.9-build*1.9 ? m*0.25 : m
        case .gear:
            let rot = active ? t*0.9 : sin(t*0.5)*0.06
            let c = cos(rot), s = sin(rot)
            let rx = x*c - y*s, ry = x*s + y*c
            let r = sqrt(rx*rx+ry*ry), ang = atan2(ry,rx)
            let teeth = 0.62 + 0.20*pow(abs(sin(ang*4)),0.6)
            let ring = stroke(abs(r-teeth*0.82),0.20)
            let hole = stroke(abs(r-0.30),0.13)
            return max(ring,hole)
        }
    }
    func render(t: Double) -> String {
        let cols = 13, rows = 11
        var out = ""
        for row in 0..<rows {
            for col in 0..<cols {
                var vec: [Double] = []
                for sy in 0..<3 { for sx in 0..<2 {
                    let x = (Double(col)+0.25+Double(sx)*0.5)/Double(cols)*2-1
                    let y = (Double(row)+(Double(sy)+0.5)/3)/Double(rows)*2-1
                    var v = mask(kind,x,y,t)
                    v = min(1,max(0,(v-0.35)*2.2)) // contraste de borda
                    vec.append(v)
                } }
                var best: Character = " "; var bd = 1e9
                for (ch,gv) in Self.glyphs {
                    var d = 0.0
                    for i in 0..<6 { let e = vec[i]-gv[i]; d += e*e }
                    if d < bd { bd = d; best = ch }
                }
                out.append(best)
            }
            if row < rows-1 { out.append("\n") }
        }
        return out
    }
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0/20.0)) { tl in
            Text(render(t: tl.date.timeIntervalSinceReferenceDate))
                .font(.system(size: 4.6, weight: .medium, design: .monospaced))
                .foregroundColor(color)
                .lineSpacing(0.5)
                .frame(width: 44, height: 44)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Liquid Glass (spec 2.3)
struct GlassBar: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26))
            .background(Color.lembraGlass.opacity(0.12), in: RoundedRectangle(cornerRadius: 26))
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.white.opacity(0.10), lineWidth: 1))
            .overlay(LinearGradient(colors:[Color.white.opacity(0.10), .clear],
                                    startPoint:.top, endPoint:.center)
                .clipShape(RoundedRectangle(cornerRadius: 26)))
            .shadow(color: .black.opacity(0.55), radius: 18, y: 8)
    }
}

// MARK: - Root
enum Tab { case home, settings }
struct ContentView: View {
    @EnvironmentObject var store: Store
    @State var tab: Tab = .home
    @State var creating = false
    @State var editing: Reminder? = nil
    @State var splash = true
    var body: some View {
        ZStack {
            Color.lembraBG.ignoresSafeArea()
            PerlinBackground()
            Group {
                if tab == .home { HomeView(editing: $editing) }
                else { SettingsView() }
            }
            VStack {
                Spacer()
                tabBar.padding(.horizontal, 20).padding(.bottom, 12)
            }
            if splash {
                ZStack { Color.lembraBG.ignoresSafeArea()
                    Text("[ Lembra ]").font(.system(size: 28, weight: .medium, design: .monospaced))
                        .foregroundColor(.lembraText)
                }.transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $creating) { CreateView(existing: nil) }
        .sheet(item: $editing) { r in CreateView(existing: r) }
        .fullScreenCover(item: $store.ringing) { r in AlarmView(reminder: r) }
        .task {
            await store.sync()
            try? await Task.sleep(nanoseconds: 900_000_000)
            withAnimation(.easeOut(duration: 0.35)) { splash = false }
        }
    }
    var tabBar: some View {
        HStack(spacing: 0) {
            barButton(.home, "Início") { withAnimation(.spring(response:0.35,dampingFraction:0.9)) { tab = .home } }
            barButton(.plus, "Criar lembrete") { creating = true }
            barButton(.gear, "Configurações") { withAnimation(.spring(response:0.35,dampingFraction:0.9)) { tab = .settings } }
        }
        .frame(height: 72).padding(.horizontal, 12)
        .modifier(GlassBar())
    }
    func barButton(_ kind: ASCIIKind, _ label: String, _ action: @escaping () -> Void) -> some View {
        let isActive = (kind == .home && tab == .home) || (kind == .gear && tab == .settings)
        return Button(action: action) {
            ASCIIIcon(kind: kind, active: isActive || kind == .plus,
                      color: kind == .plus || isActive ? .lembraGreen : .lembraSecondary)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(isActive ? Color.lembraGreen.opacity(0.07) : .clear,
                            in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - Home (spec 4)
struct HomeView: View {
    @EnvironmentObject var store: Store
    @Binding var editing: Reminder?
    var upcoming: [Reminder] { store.reminders.filter { !$0.done }.sorted { $0.date < $1.date } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    Text("[ Lembra ]").font(.system(size: 25, weight: .medium, design: .monospaced))
                        .foregroundColor(.lembraText)
                    Spacer()
                    Text("● ACTIVE").font(.system(size: 9, design: .monospaced))
                        .tracking(1.2).foregroundColor(.lembraGreen)
                }.padding(.top, 24)
                if let next = upcoming.first {
                    Spacer().frame(height: 68)
                    Text("NEXT REMINDER").font(.system(size: 10, design: .monospaced))
                        .tracking(1.5).foregroundColor(.lembraSecondary)
                    HStack(alignment: .center) {
                        Text(next.date, format: .dateTime.hour().minute())
                            .font(.system(size: 68, weight: .light)).tracking(-2)
                            .foregroundColor(.lembraText)
                        Spacer()
                        ProgressRing(until: next.date)
                    }
                    Text(next.title).font(.system(size: 18, weight: .medium)).foregroundColor(.lembraText)
                    Text("\(dayLabel(next.date)) · \(next.repeatText)")
                        .font(.system(size: 12)).foregroundColor(.lembraSecondary).padding(.top, 2)
                        .onTapGesture { editing = next }
                    Spacer().frame(height: 54)
                    HStack {
                        Text("UPCOMING").font(.system(size: 10, design: .monospaced)).foregroundColor(.lembraSecondary)
                        Spacer()
                        Text(String(format: "%02d ITEMS", upcoming.count))
                            .font(.system(size: 10, design: .monospaced)).foregroundColor(.lembraSecondary)
                    }
                    ForEach(upcoming) { r in row(r) }
                } else {
                    Spacer().frame(height: 180)
                    VStack(spacing: 8) {
                        Text("Nothing scheduled.").font(.system(size: 18, weight: .medium)).foregroundColor(.lembraText)
                        Text("Your time is yours.").font(.system(size: 13)).foregroundColor(.lembraSecondary)
                        Text("[ + ] Create your first reminder")
                            .font(.system(size: 12, design: .monospaced)).foregroundColor(.lembraGreen).padding(.top, 16)
                    }.frame(maxWidth: .infinity)
                }
                Text(store.syncStatus).font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.lembraSecondary).padding(.top, 28)
                    .onTapGesture { Task { await store.sync() } }
                Spacer().frame(height: 120)
            }.padding(.horizontal, 24)
        }
    }
    func row(_ r: Reminder) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Rectangle().fill(r.color).frame(width: 3, height: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(r.title).font(.system(size: 16, weight: .medium)).foregroundColor(.lembraText)
                    Text("\(dayLabel(r.date)) · \(r.repeatText)").font(.system(size: 12)).foregroundColor(.lembraSecondary)
                }
                Spacer()
                Text(r.date, format: .dateTime.hour().minute())
                    .font(.system(size: 17, weight: .medium)).foregroundColor(.lembraText)
            }.frame(height: 66).contentShape(Rectangle())
            Rectangle().fill(Color(hex:"#292929")).frame(height: 0.5)
        }
        .onTapGesture { editing = r }
        .contextMenu {
            Button { editing = r } label: { Text("Editar") }
            Button(role: .destructive) { store.delete(r) } label: { Text("Excluir") }
        }
    }
    func dayLabel(_ d: Date) -> String {
        if Calendar.current.isDateInToday(d) { return "Today" }
        if Calendar.current.isDateInTomorrow(d) { return "Tomorrow" }
        return d.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }
}
struct ProgressRing: View {
    let until: Date
    var body: some View {
        let frac = min(1, max(0.03, 1 - until.timeIntervalSinceNow / 86400))
        ZStack {
            Circle().stroke(Color.white.opacity(0.10), lineWidth: 2)
            Circle().trim(from: 0, to: frac)
                .stroke(Color.lembraGreen, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }.frame(width: 44, height: 44)
    }
}

// MARK: - Create (spec 5)
struct CreateView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let existing: Reminder?
    @State var title = ""
    @State var date = Date().addingTimeInterval(3600)
    @State var colorHex = "#B4F36A"
    @State var weekdays: Set<Int> = []
    @State var loud = true
    @State var vibrate = true
    @FocusState var nameFocused: Bool
    var valid: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty }
    var body: some View {
        ZStack {
            Color.lembraBG.ignoresSafeArea(); PerlinBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("[ L ]").font(.system(size: 15, design: .monospaced)).foregroundColor(.lembraText)
                        Spacer()
                        Text(existing == nil ? "New reminder" : "Edit reminder")
                            .font(.system(size: 17, weight: .medium)).foregroundColor(.lembraText)
                        Spacer()
                        Button("Save") { save() }.font(.system(size: 14, weight: .semibold))
                            .foregroundColor(valid ? .lembraGreen : .lembraSecondary).disabled(!valid)
                    }.frame(height: 56)
                    Spacer().frame(height: 42)
                    label("REMINDER NAME")
                    TextField("What do you need to remember?", text: $title)
                        .font(.system(size: 18)).foregroundColor(.lembraText)
                        .focused($nameFocused).frame(minHeight: 58)
                    Rectangle().fill(nameFocused ? Color.lembraGreen : Color(hex:"#343434"))
                        .frame(height: 1).animation(.easeInOut(duration: 0.18), value: nameFocused)
                    Spacer().frame(height: 32)
                    label("TIME")
                    DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                        .datePickerStyle(.wheel).labelsHidden().colorScheme(.dark)
                        .frame(maxWidth: .infinity)
                    Spacer().frame(height: 24)
                    label("COLOR")
                    HStack(spacing: 14) {
                        ForEach(palette, id: \.self) { hex in
                            Circle().fill(Color(hex: hex)).frame(width: 34, height: 34)
                                .overlay(Circle().stroke(Color.white, lineWidth: colorHex == hex ? 1.5 : 0)
                                    .padding(-4))
                                .overlay(Circle().fill(Color.white).frame(width: 6, height: 6)
                                    .opacity(colorHex == hex ? 1 : 0))
                                .scaleEffect(colorHex == hex ? 1.08 : 1)
                                .animation(.easeInOut(duration: 0.16), value: colorHex)
                                .onTapGesture { colorHex = hex }
                        }
                    }.padding(.vertical, 8)
                    Spacer().frame(height: 24)
                    label("REPEAT")
                    HStack(spacing: 8) {
                        ForEach(Array(zip([2,3,4,5,6,7,1], ["M","T","W","T","F","S","S"])), id: \.0) { day, letter in
                            Text(letter).font(.system(size: 13, weight: .medium))
                                .frame(width: 36, height: 36)
                                .background(weekdays.contains(day) ? Color.lembraGreen : Color(hex:"#18191B"),
                                            in: Circle())
                                .foregroundColor(weekdays.contains(day) ? Color(hex:"#101010") : .lembraSecondary)
                                .onTapGesture {
                                    if weekdays.contains(day) { weekdays.remove(day) } else { weekdays.insert(day) }
                                }
                        }
                    }.padding(.vertical, 8)
                    Text(weekdays.isEmpty ? "Once · \(date.formatted(.dateTime.month(.wide).day()))"
                         : (weekdays == [2,3,4,5,6] ? "Every weekday" : "Repeats weekly"))
                        .font(.system(size: 12)).foregroundColor(.lembraSecondary)
                    Spacer().frame(height: 24)
                    label("ALERT")
                    VStack(spacing: 0) {
                        Toggle("Alarm sound · Wake-up style", isOn: $loud)
                        Divider().background(Color(hex:"#292929"))
                        Toggle("Vibration", isOn: $vibrate)
                    }.tint(.lembraGreen).foregroundColor(.lembraText)
                    .padding(16).background(Color.lembraGlass.opacity(0.10),
                        in: RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.08)))
                    Spacer().frame(height: 32)
                    Button { save() } label: {
                        Text("[ Save reminder ]").font(.system(size: 16, weight: .semibold, design: .monospaced))
                            .foregroundColor(Color(hex:"#101010"))
                            .frame(maxWidth: .infinity).frame(height: 54)
                            .background(valid ? Color.lembraGreen : Color.lembraSecondary,
                                        in: RoundedRectangle(cornerRadius: 18))
                    }.disabled(!valid)
                    Spacer().frame(height: 40)
                }.padding(.horizontal, 24)
            }
        }
        .onAppear {
            if let e = existing {
                title = e.title; date = e.date; colorHex = e.colorHex
                weekdays = Set(e.weekdays); loud = e.loud; vibrate = e.vibrate
            }
        }
    }
    func label(_ s: String) -> some View {
        Text(s).font(.system(size: 10, design: .monospaced)).tracking(1.5)
            .foregroundColor(.lembraSecondary).padding(.bottom, 8)
    }
    func save() {
        var r = existing ?? Reminder(title: title, date: date)
        r.title = title; r.date = date; r.colorHex = colorHex
        r.weekdays = Array(weekdays).sorted(); r.loud = loud; r.vibrate = vibrate
        r.done = false
        if existing == nil { store.add(r) } else { store.update(r) }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}

// MARK: - Alarm (spec 6)
struct AlarmView: View {
    @EnvironmentObject var store: Store
    let reminder: Reminder
    @State var completed = false
    @State var pulse = false
    let timer = Timer.publish(every: 0.9, on: .main, in: .common).autoconnect()
    var body: some View {
        ZStack {
            Color.lembraBG.ignoresSafeArea(); PerlinBackground()
            VStack(spacing: 0) {
                Text("[ Lembra ]").font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.lembraText).padding(.top, 80)
                Spacer()
                Circle().fill(reminder.color).frame(width: 12, height: 12)
                    .scaleEffect(pulse ? 1.5 : 1).opacity(pulse ? 0.6 : 1)
                    .animation(.easeInOut(duration: 0.9), value: pulse)
                Text(completed ? "[ completed ]" : reminder.title)
                    .font(.system(size: 22, weight: .medium, design: completed ? .monospaced : .default))
                    .foregroundColor(.lembraText).padding(.top, 20)
                Text(reminder.date, format: .dateTime.hour().minute())
                    .font(.system(size: 76, weight: .light)).tracking(-2.5).foregroundColor(.lembraText)
                Text(reminder.date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)).uppercased())
                    .font(.system(size: 11, design: .monospaced)).foregroundColor(.lembraSecondary)
                Spacer()
                Button {
                    completed = true
                    var r = reminder; r.done = true; store.update(r)
                    DispatchQueue.main.asyncAfter(deadline: .now()+0.8) { store.ringing = nil }
                } label: {
                    VStack(spacing: 2) {
                        Text("feito").font(.system(size: 18, weight: .semibold))
                        Text("MARK AS COMPLETED").font(.system(size: 9, design: .monospaced)).tracking(1.2)
                    }.foregroundColor(Color(hex:"#101010"))
                    .frame(maxWidth: .infinity).frame(height: 62)
                    .background(Color.lembraGreen, in: RoundedRectangle(cornerRadius: 20))
                }
                Button { store.snooze(reminder) } label: {
                    VStack(spacing: 2) {
                        Text("snooze").font(.system(size: 17, weight: .medium))
                        Text("REMIND ME LATER · \(reminder.snoozeMinutes) MIN")
                            .font(.system(size: 9, design: .monospaced)).tracking(1.2)
                    }.foregroundColor(.lembraText)
                    .frame(maxWidth: .infinity).frame(height: 58)
                    .background(Color.lembraGlass.opacity(0.14), in: RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.10)))
                }.padding(.top, 12).padding(.bottom, 32)
            }.padding(.horizontal, 24)
        }
        .onReceive(timer) { _ in
            pulse.toggle()
            if reminder.vibrate { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
        }
    }
}

// MARK: - Settings (spec 7)
struct SettingsView: View {
    @EnvironmentObject var store: Store
    @AppStorage("asciiBG") var asciiBG = true
    @AppStorage("asciiAnim") var asciiAnim = true
    @AppStorage("snoozeDefault") var snoozeDefault = 9
    @AppStorage("vibration") var vibration = true
    @AppStorage("haptics") var haptics = true
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("[ Lembra ]").font(.system(size: 15, design: .monospaced)).foregroundColor(.lembraSecondary)
                Text("Settings").font(.system(size: 27, weight: .semibold)).foregroundColor(.lembraText).padding(.top, 8)
                Text("Make it yours.").font(.system(size: 13)).foregroundColor(.lembraSecondary).padding(.top, 2)
                section("ALARM")
                rowToggle("Vibration", $vibration)
                HStack {
                    Text("Snooze duration").foregroundColor(.lembraText)
                    Spacer()
                    Picker("", selection: $snoozeDefault) {
                        ForEach([5,9,10,15], id: \.self) { Text("\($0) min").tag($0) }
                    }.tint(.lembraGreen)
                }.frame(height: 52)
                hairline
                section("APPEARANCE")
                rowToggle("ASCII background", $asciiBG)
                rowToggle("ASCII animation", $asciiAnim)
                rowToggle("Haptic feedback", $haptics)
                section("GENERAL")
                infoRow("Alarm system", "Notifications · time-sensitive")
                infoRow("Sync", store.syncStatus)
                Button { Task { await store.sync() } } label: {
                    Text("[ sync now ]").font(.system(size: 13, design: .monospaced)).foregroundColor(.lembraGreen)
                }.frame(height: 52)
                hairline
                VStack(spacing: 4) {
                    Text("[ L ]").font(.system(size: 20, design: .monospaced)).foregroundColor(.lembraText)
                    Text("LEMBRA · VERSION 1.0").font(.system(size: 10, design: .monospaced)).foregroundColor(.lembraSecondary)
                    Text("Made to remember.").font(.system(size: 12)).foregroundColor(.lembraSecondary)
                }.frame(maxWidth: .infinity).padding(.top, 48).padding(.bottom, 120)
            }.padding(.horizontal, 24).padding(.top, 24)
        }
    }
    var hairline: some View { Rectangle().fill(Color(hex:"#292929")).frame(height: 0.5) }
    func section(_ s: String) -> some View {
        Text(s).font(.system(size: 10, design: .monospaced)).tracking(1.5)
            .foregroundColor(.lembraSecondary).padding(.top, 36).padding(.bottom, 4)
    }
    func rowToggle(_ s: String, _ b: Binding<Bool>) -> some View {
        VStack(spacing: 0) {
            Toggle(s, isOn: b).tint(.lembraGreen).foregroundColor(.lembraText).frame(height: 52)
            hairline
        }
    }
    func infoRow(_ s: String, _ v: String) -> some View {
        VStack(spacing: 0) {
            HStack { Text(s).foregroundColor(.lembraText); Spacer()
                Text(v).font(.system(size: 13)).foregroundColor(.lembraSecondary) }.frame(height: 52)
            hairline
        }
    }
}

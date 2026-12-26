import SwiftUI
import AudioToolbox
import AVFoundation

// MARK: - Tema: preto, cinza Liquid Glass, um acento verde, ASCII fraco
enum Tema {
    static let acento = Color(red: 0.49, green: 0.97, blue: 0.63)
    static let texto = Color(white: 0.91)
    static let textoFraco = Color(white: 0.55)
    static let textoApagado = Color(white: 0.38)
}

func mono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    .system(size: size, weight: weight, design: .monospaced)
}

// Capsula de vidro cinza translucido (Liquid Glass): material + veu cinza,
// brilho no topo, borda fina. Nada de branco solido.
struct GlassCapsule: ViewModifier {
    var corner: CGFloat = 999
    var veil: Double = 0.13
    func body(content: Content) -> some View {
        content.background {
            let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
            shape.fill(.ultraThinMaterial)
                .overlay(shape.fill(
                    LinearGradient(colors: [Color(white: 0.62).opacity(veil + 0.05),
                                            Color(white: 0.42).opacity(veil)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)))
                .overlay(shape.stroke(
                    LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.05)],
                                   startPoint: .top, endPoint: .bottom), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.45), radius: 12, y: 6)
        }
    }
}
extension View {
    func glassCapsule(corner: CGFloat = 999, veil: Double = 0.13) -> some View {
        modifier(GlassCapsule(corner: corner, veil: veil))
    }
}

// MARK: - Fundo: Perlin (fBm) -> gradiente de caracteres ASCII, deriva lenta e fraca
struct PerlinASCIIBackground: View {
    private let ramp: [Character] = [" ", ".", "·", ":", ";", "+", "*", "#", "%", "@"]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 10.0)) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let cellW: CGFloat = 12, cellH: CGFloat = 16
                let cols = Int(size.width / cellW) + 1
                let rows = Int(size.height / cellH) + 1
                let driftX = t * 0.018, driftY = t * 0.011
                for row in 0..<rows {
                    let yFrac = Double(row) / Double(max(rows - 1, 1))
                    let vertical = 0.25 + 0.75 * yFrac * yFrac
                    for col in 0..<cols {
                        let nx = Double(col) * 0.055 + driftX
                        let ny = Double(row) * 0.055 + driftY
                        let density = fbm(nx, ny)
                        let shaped = pow(density, 1.6) * vertical
                        let idx = min(ramp.count - 1, Int(shaped * Double(ramp.count)))
                        if idx == 0 { continue }
                        var ctx = context
                        ctx.opacity = 0.05 + 0.30 * shaped
                        let ch = Text(String(ramp[idx]))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(Tema.acento)
                        ctx.draw(ch, at: CGPoint(x: CGFloat(col) * cellW + cellW / 2,
                                                 y: CGFloat(row) * cellH + cellH / 2))
                    }
                }
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private func hash(_ ix: Int, _ iy: Int) -> Double {
        var n = ix &* 374761393 &+ iy &* 668265263
        n = (n ^ (n >> 13)) &* 1274126177
        return Double((n ^ (n >> 16)) & 0xFFFF) / 65535.0
    }
    private func noise(_ x: Double, _ y: Double) -> Double {
        let ix = Int(floor(x)), iy = Int(floor(y))
        let fx = x - Double(ix), fy = y - Double(iy)
        let sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy)
        let a = hash(ix, iy), b = hash(ix + 1, iy)
        let c = hash(ix, iy + 1), d = hash(ix + 1, iy + 1)
        return a + (b - a) * sx + (c - a) * sy + (a - b - c + d) * sx * sy
    }
    private func fbm(_ x: Double, _ y: Double) -> Double {
        var sum = 0.0, amp = 0.5, fx = x, fy = y
        for _ in 0..<4 {
            sum += amp * noise(fx, fy)
            fx = fx * 2.03 + 11.3; fy = fy * 2.03 + 7.9
            amp *= 0.5
        }
        return min(max(sum / 0.9375, 0), 1)
    }
}

struct BracketTitle: View {
    var word: String
    var size: CGFloat = 26
    var body: some View {
        HStack(spacing: 8) {
            Text("[").foregroundStyle(Tema.acento)
            Text(word).foregroundStyle(Tema.texto)
            Text("]").foregroundStyle(Tema.acento)
        }
        .font(mono(size, .medium))
    }
}

private func horaCurta(_ d: Date) -> String {
    let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d)
}
private func dataCurta(_ d: Date) -> String {
    let f = DateFormatter(); f.locale = Locale(identifier: "pt_BR")
    f.dateFormat = "EEE d MMM"
    return f.string(from: d).replacingOccurrences(of: ".", with: "").lowercased()
}

// MARK: - Tela principal
struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var editing: Reminder? = nil
    @State private var adding = false

    var body: some View {
        ZStack {
            PerlinASCIIBackground()
            VStack(alignment: .leading, spacing: 0) {
                header
                if store.reminders.isEmpty {
                    Text("[ nenhum reminder ]")
                        .font(mono(14)).foregroundStyle(Tema.textoFraco)
                        .padding(.top, 64)
                }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        ForEach(store.reminders) { r in
                            row(r).onTapGesture { editing = r }
                        }
                    }
                    .padding(.top, 34)
                    .padding(.bottom, 110)
                }
            }
            .padding(.horizontal, 24)
            VStack {
                Spacer()
                bottomBar
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $adding) {
            EditView(reminder: Reminder(title: "", date: Date().addingTimeInterval(3600))) {
                store.add($0)
            }
        }
        .sheet(item: $editing) { r in
            EditView(reminder: r, onDelete: { store.delete(r) }) { store.update($0) }
        }
        .fullScreenCover(item: $store.ringing) { r in
            AlarmView(reminder: r)
        }
        .task { await store.sync() }
    }

    var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            BracketTitle(word: "lembra")
            Text(dataCurta(Date()))
                .font(mono(12)).foregroundStyle(Tema.textoFraco)
        }
        .padding(.top, 26)
    }

    func row(_ r: Reminder) -> some View {
        HStack(spacing: 14) {
            Button {
                store.toggleDone(r)
            } label: {
                Circle()
                    .fill(r.done ? Tema.textoApagado : r.color)
                    .frame(width: 9, height: 9)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(r.title.isEmpty ? "(sem titulo)" : r.title)
                    .font(mono(15))
                    .foregroundStyle(Tema.texto)
                    .strikethrough(r.done, color: Tema.textoFraco)
                    .lineLimit(1)
                let sub = [r.repeatRule == .none ? dataCurta(r.date) : r.repeatRule.label,
                           r.loud ? "alarme" : nil].compactMap { $0 }.joined(separator: " · ")
                if !sub.isEmpty {
                    Text(sub).font(mono(11)).foregroundStyle(Tema.textoFraco)
                }
            }
            Spacer()
            Text(horaCurta(r.date))
                .font(mono(14)).foregroundStyle(Color(white: 0.72))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 17)
        .glassCapsule()
        .opacity(r.done ? 0.45 : 1)
    }

    var bottomBar: some View {
        HStack(spacing: 14) {
            HStack(spacing: 26) {
                HStack(spacing: 7) {
                    Circle().fill(Tema.acento).frame(width: 6, height: 6)
                    Text("[ home ]").foregroundStyle(Tema.texto)
                }
                Button("[ sync ]") { Task { await store.sync() } }
                    .foregroundStyle(Tema.textoFraco)
                if !store.syncStatus.isEmpty {
                    Text(store.syncStatus)
                        .font(mono(10)).foregroundStyle(Tema.textoApagado)
                        .lineLimit(1)
                }
            }
            .font(mono(13))
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
            .glassCapsule()
            Spacer()
            Button {
                adding = true
            } label: {
                Text("+").font(mono(22, .light)).foregroundStyle(Tema.texto)
                    .frame(width: 54, height: 54)
                    .glassCapsule(veil: 0.17)
            }
        }
    }
}

// MARK: - Criar / editar
struct EditView: View {
    @Environment(\.dismiss) var dismiss
    @State var reminder: Reminder
    var onDelete: (() -> Void)? = nil
    var onSave: (Reminder) -> Void

    var body: some View {
        ZStack {
            PerlinASCIIBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 26) {
                    BracketTitle(word: onDelete == nil ? "novo" : "editar")
                        .padding(.top, 30)

                    field("nome") {
                        TextField("acordar cedo_", text: $reminder.title)
                            .font(mono(16)).foregroundStyle(Tema.texto)
                            .padding(.horizontal, 20).padding(.vertical, 16)
                            .glassCapsule()
                    }
                    field("nota") {
                        TextField("opcional", text: $reminder.note)
                            .font(mono(14)).foregroundStyle(Tema.texto)
                            .padding(.horizontal, 20).padding(.vertical, 14)
                            .glassCapsule()
                    }
                    field("quando") {
                        DatePicker("", selection: $reminder.date)
                            .labelsHidden()
                            .colorScheme(.dark)
                            .padding(.horizontal, 16).padding(.vertical, 10)
                            .glassCapsule()
                    }
                    field("repetir") {
                        Picker("", selection: $reminder.repeatRule) {
                            ForEach(RepeatRule.allCases) { Text($0.label).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .colorScheme(.dark)
                    }
                    field("cor") {
                        HStack(spacing: 16) {
                            ForEach(palette, id: \.self) { hex in
                                Button {
                                    reminder.colorHex = hex
                                } label: {
                                    Circle().fill(Color(hex: hex))
                                        .frame(width: 26, height: 26)
                                        .overlay(Circle().stroke(.white.opacity(0.85),
                                            lineWidth: reminder.colorHex == hex ? 2 : 0)
                                            .padding(-5))
                                }
                            }
                            ColorPicker("", selection: Binding(
                                get: { reminder.color },
                                set: { reminder.colorHex = $0.hexString }))
                                .labelsHidden()
                        }
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        asciiToggle("alarme barulhento", isOn: $reminder.loud)
                        HStack(spacing: 12) {
                            Text("[\(reminder.snoozeMinutes)]")
                                .foregroundStyle(Tema.acento)
                            Text("snooze (min)").foregroundStyle(Tema.texto)
                            Spacer()
                            Stepper("", value: $reminder.snoozeMinutes, in: 1...60)
                                .labelsHidden().colorScheme(.dark)
                        }
                        .font(mono(14))
                    }

                    Button {
                        onSave(reminder); dismiss()
                    } label: {
                        Text("[ salvar ]")
                            .font(mono(15, .medium)).foregroundStyle(Tema.texto)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .glassCapsule(veil: 0.19)
                    }
                    if let onDelete {
                        Button("[ apagar ]") { onDelete(); dismiss() }
                            .font(mono(13))
                            .foregroundStyle(Color(red: 0.85, green: 0.45, blue: 0.45))
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .preferredColorScheme(.dark)
    }

    func field<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(label).font(mono(11)).foregroundStyle(Tema.textoFraco)
            content()
        }
    }

    func asciiToggle(_ label: String, isOn: Binding<Bool>) -> some View {
        Button {
            isOn.wrappedValue.toggle()
        } label: {
            HStack(spacing: 12) {
                Text(isOn.wrappedValue ? "[x]" : "[ ]")
                    .foregroundStyle(isOn.wrappedValue ? Tema.acento : Tema.textoFraco)
                Text(label).foregroundStyle(Tema.texto)
                Spacer()
            }
            .font(mono(14))
            .contentShape(Rectangle())
        }
    }
}

// MARK: - Alarme tocando
struct AlarmView: View {
    @EnvironmentObject var store: Store
    let reminder: Reminder
    @State private var player: AVAudioPlayer? = nil
    @State private var timer: Timer? = nil
    @State private var pulse = false

    var body: some View {
        ZStack {
            PerlinASCIIBackground()
            VStack(spacing: 0) {
                Spacer()
                Text("*")
                    .font(mono(20)).foregroundStyle(Tema.acento)
                    .opacity(pulse ? 1 : 0.35)
                    .padding(.bottom, 26)
                Text(horaCurta(reminder.date))
                    .font(.system(size: 76, weight: .light, design: .monospaced))
                    .foregroundStyle(Tema.texto)
                Text(reminder.title.isEmpty ? "(sem titulo)" : reminder.title)
                    .font(mono(17)).foregroundStyle(Tema.texto)
                    .multilineTextAlignment(.center)
                    .padding(.top, 18)
                Text("alarme · vibrando")
                    .font(mono(12)).foregroundStyle(Tema.textoFraco)
                    .padding(.top, 8)
                if !reminder.note.isEmpty {
                    Text(reminder.note)
                        .font(mono(13)).foregroundStyle(Tema.textoFraco)
                        .multilineTextAlignment(.center)
                        .padding(.top, 14)
                }
                Spacer()
                VStack(spacing: 14) {
                    Button {
                        stop()
                        var r = reminder; r.done = true
                        store.ringing = nil; store.update(r)
                    } label: {
                        Text("[ feito ]")
                            .font(mono(15, .medium)).foregroundStyle(Tema.texto)
                            .frame(maxWidth: .infinity).padding(.vertical, 19)
                            .glassCapsule(veil: 0.19)
                    }
                    Button {
                        stop(); store.snooze(reminder)
                    } label: {
                        Text("[ snooze \(reminder.snoozeMinutes)min ]")
                            .font(mono(14)).foregroundStyle(Tema.textoFraco)
                            .frame(maxWidth: .infinity).padding(.vertical, 17)
                            .glassCapsule(veil: 0.07)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
        }
        .onAppear { start() }
        .onDisappear { stop() }
    }

    func start() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        if let url = Bundle.main.url(forResource: "alarm", withExtension: "wav") {
            player = try? AVAudioPlayer(contentsOf: url)
            player?.numberOfLoops = -1
            player?.volume = 1.0
            player?.play()
        }
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        timer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { _ in
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
            withAnimation(.easeInOut(duration: 0.5)) { pulse.toggle() }
        }
    }
    func stop() {
        player?.stop(); timer?.invalidate(); timer = nil
    }
}

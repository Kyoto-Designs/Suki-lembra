import SwiftUI
import AudioToolbox
import AVFoundation

struct GlassCard: ViewModifier {
    var tint: Color
    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(tint.opacity(0.55), lineWidth: 1))
                    .shadow(color: tint.opacity(0.25), radius: 14, y: 4)
            }
    }
}
extension View {
    func glassCard(tint: Color) -> some View { modifier(GlassCard(tint: tint)) }
}

let asciiBell = """
   [ ]  *  [ ]
      *   *
   [ ]  *  [ ]
      .-\"\"-.
     /_...._\\
     \\      /
      '-..-'
        **
"""

struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var editing: Reminder? = nil
    @State private var adding = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                header
                if store.reminders.isEmpty {
                    Text("[ nenhum reminder ]\n[ toca em [add] ]")
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.top, 40)
                }
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(store.reminders) { r in
                            row(r).onTapGesture { editing = r }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 90)
                }
            }
            VStack {
                Spacer()
                HStack {
                    Button("[sync]") { Task { await store.sync() } }
                    Spacer()
                    Text(store.syncStatus).foregroundStyle(.gray)
                    Spacer()
                    Button("[add]") { adding = true }
                        .foregroundStyle(Color(hex: "#C6FF4D"))
                }
                .font(.system(.body, design: .monospaced).bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 20).padding(.vertical, 14)
                .glassCard(tint: .white)
                .padding(.horizontal, 16).padding(.bottom, 10)
            }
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
        VStack(spacing: 6) {
            Text(asciiBell)
                .font(.system(size: 13, design: .monospaced))
                .foregroundStyle(Color(hex: "#FF6FAE"))
                .multilineTextAlignment(.center)
            Text("suki lembra")
                .font(.system(size: 34, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
            Text("reminders, sem esquecer. *")
                .font(.system(.footnote, design: .monospaced))
                .foregroundStyle(.gray)
        }
        .padding(.top, 18)
    }

    func row(_ r: Reminder) -> some View {
        HStack(spacing: 14) {
            Button(r.done ? "[*]" : "[ ]") { store.toggleDone(r) }
                .font(.system(.title3, design: .monospaced).bold())
                .foregroundStyle(r.color)
            VStack(alignment: .leading, spacing: 3) {
                Text(r.title.isEmpty ? "(sem titulo)" : r.title)
                    .font(.system(.headline, design: .monospaced))
                    .foregroundStyle(.white)
                    .strikethrough(r.done, color: r.color)
                Text("\(r.date.formatted(date: .abbreviated, time: .shortened))  *  \(r.repeatRule.label)\(r.loud ? "  *  ALARME" : "")")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.gray)
                if !r.note.isEmpty {
                    Text(r.note)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.gray)
                }
            }
            Spacer()
            Circle().fill(r.color).frame(width: 14, height: 14)
                .shadow(color: r.color, radius: 6)
        }
        .padding(16)
        .glassCard(tint: r.color)
        .opacity(r.done ? 0.45 : 1)
    }
}

struct EditView: View {
    @Environment(\.dismiss) var dismiss
    @State var reminder: Reminder
    var onDelete: (() -> Void)? = nil
    var onSave: (Reminder) -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("[ reminder ]")
                        .font(.system(.title2, design: .monospaced).bold())
                        .foregroundStyle(.white)
                    TextField("titulo", text: $reminder.title)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(14).glassCard(tint: reminder.color)
                    TextField("nota (opcional)", text: $reminder.note)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(14).glassCard(tint: .white)
                    DatePicker("quando", selection: $reminder.date)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(14).glassCard(tint: .white)
                    Picker("repetir", selection: $reminder.repeatRule) {
                        ForEach(RepeatRule.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Text("[ cor ]")
                        .font(.system(.body, design: .monospaced)).foregroundStyle(.gray)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(palette, id: \.self) { hex in
                            Button {
                                reminder.colorHex = hex
                            } label: {
                                Circle().fill(Color(hex: hex)).frame(width: 40, height: 40)
                                    .overlay(Circle().stroke(.white,
                                        lineWidth: reminder.colorHex == hex ? 3 : 0))
                                    .shadow(color: Color(hex: hex), radius: 8)
                            }
                        }
                    }
                    ColorPicker("cor livre", selection: Binding(
                        get: { reminder.color },
                        set: { reminder.colorHex = $0.hexString }))
                        .font(.system(.body, design: .monospaced)).foregroundStyle(.white)
                    Toggle("[*] alarme barulhento + vibrar", isOn: $reminder.loud)
                        .font(.system(.body, design: .monospaced)).foregroundStyle(.white)
                        .tint(reminder.color)
                    Stepper("snooze: \(reminder.snoozeMinutes) min",
                            value: $reminder.snoozeMinutes, in: 1...60)
                        .font(.system(.body, design: .monospaced)).foregroundStyle(.white)
                    HStack {
                        if let onDelete {
                            Button("[apagar]") { onDelete(); dismiss() }
                                .foregroundStyle(.red)
                        }
                        Spacer()
                        Button("[salvar]") { onSave(reminder); dismiss() }
                            .foregroundStyle(Color(hex: "#C6FF4D"))
                    }
                    .font(.system(.title3, design: .monospaced).bold())
                }
                .padding(20)
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct AlarmView: View {
    @EnvironmentObject var store: Store
    let reminder: Reminder
    @State private var player: AVAudioPlayer? = nil
    @State private var timer: Timer? = nil
    @State private var pulse = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 22) {
                Text(asciiBell)
                    .font(.system(size: 16, design: .monospaced))
                    .foregroundStyle(reminder.color)
                    .scaleEffect(pulse ? 1.08 : 0.96)
                Text("[ * ALARME * ]")
                    .font(.system(.headline, design: .monospaced).bold())
                    .foregroundStyle(.gray)
                Text(reminder.title)
                    .font(.system(size: 36, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                if !reminder.note.isEmpty {
                    Text(reminder.note)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.gray)
                }
                HStack(spacing: 16) {
                    Button("[snooze \(reminder.snoozeMinutes)min]") {
                        stop(); store.snooze(reminder)
                    }
                    .foregroundStyle(.white)
                    Button("[feito]") {
                        stop()
                        var r = reminder; r.done = true
                        store.ringing = nil; store.update(r)
                    }
                    .foregroundStyle(Color(hex: "#C6FF4D"))
                }
                .font(.system(.title3, design: .monospaced).bold())
                .padding(.top, 20)
            }
            .padding(24)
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

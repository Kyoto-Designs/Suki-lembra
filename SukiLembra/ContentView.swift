import SwiftUI
import Combine
import UserNotifications

// MARK: - [ Lembre ] FINAL 3.0 — login + sync Cloudflare, relogio digital
// Backend: Cloudflare Worker + KV (lembre-api.lembre-pan.workers.dev)
// Firebase nao entrou: sem conta/conector Firebase disponivel.
// Performance: relogio 1x/s (so texto), fundo ASCII estatico 1x,
// vidro oficial do sistema, sync so quando muda/entrar. Nada por frame.

private let accent = Color(red: 0.71, green: 0.95, blue: 0.42) // #B4F36A
private let apiBase = "https://lembre-api.pages.dev"

// MARK: Liquid Glass oficial

enum GlassShape { case capsule, rounded(CGFloat), circle }

extension View {
    @ViewBuilder
    func liquidGlass(_ shape: GlassShape, tint: Color? = nil, interactive: Bool = true) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(glassValue(tint: tint, interactive: interactive), in: anyShape(shape))
        } else {
            self.background(.ultraThinMaterial, in: anyShape(shape))
                .background((tint ?? .clear).opacity(tint == nil ? 0 : 0.35), in: anyShape(shape))
                .overlay(anyShape(shape).stroke(.white.opacity(0.15), lineWidth: 1))
        }
    }
    @available(iOS 26.0, *)
    private func glassValue(tint: Color?, interactive: Bool) -> Glass {
        var glass = Glass.regular
        if let tint { glass = glass.tint(tint) }
        if interactive { glass = glass.interactive() }
        return glass
    }
    private func anyShape(_ shape: GlassShape) -> AnyShape {
        switch shape {
        case .capsule: return AnyShape(Capsule())
        case .rounded(let r): return AnyShape(RoundedRectangle(cornerRadius: r))
        case .circle: return AnyShape(Circle())
        }
    }
}

// MARK: Modelo

struct Reminder: Codable, Identifiable, Equatable {
    var id: String = UUID().uuidString
    var title: String
    var note: String = ""
    var date: Date
    var done: Bool = false
    var color: Int = 0
    var updatedAt: Date = Date()
}

private let palette: [Color] = [
    accent,
    Color(red: 0.56, green: 0.66, blue: 1.0),
    Color(red: 0.91, green: 0.66, blue: 0.79),
    Color(red: 0.90, green: 0.72, blue: 0.48),
    Color(red: 0.60, green: 0.57, blue: 0.91),
    Color(red: 0.45, green: 0.79, blue: 0.75),
    Color(red: 0.89, green: 0.50, blue: 0.50),
    Color(red: 0.76, green: 0.76, blue: 0.76),
]

extension JSONEncoder {
    static var lembre: JSONEncoder {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e
    }
}
extension JSONDecoder {
    static var lembre: JSONDecoder {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d
    }
}

// MARK: Store (local + Cloudflare sync)

@MainActor
final class Store: ObservableObject {
    @Published var reminders: [Reminder] = []
    @Published var username: String? = UserDefaults.standard.string(forKey: "lembre.username")
    @Published var guest: Bool = UserDefaults.standard.bool(forKey: "lembre.guest")
    @Published var status: String = ""
    @Published var busy = false

    private var token: String? {
        get { UserDefaults.standard.string(forKey: "lembre.token") }
        set { if let newValue { UserDefaults.standard.set(newValue, forKey: "lembre.token") } else { UserDefaults.standard.removeObject(forKey: "lembre.token") } }
    }
    private var pushTask: Task<Void, Never>?

    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("lembre-reminders.json")
    }

    init() {
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder.lembre.decode([Reminder].self, from: data) {
            reminders = decoded
        }
        sort()
    }

    var loggedIn: Bool { username != nil && token != nil }
    var next: Reminder? { reminders.first { !$0.done && $0.date > Date().addingTimeInterval(-3600) } }

    private func sort() { reminders.sort { $0.date < $1.date } }

    private func persist(push: Bool = true) {
        sort()
        if let data = try? JSONEncoder.lembre.encode(reminders) {
            try? data.write(to: fileURL, options: .atomic)
        }
        scheduleNotifications()
        if push && loggedIn { schedulePush() }
    }

    func add(_ r: Reminder) { reminders.append(r); persist() }
    func toggle(_ r: Reminder) {
        guard let i = reminders.firstIndex(where: { $0.id == r.id }) else { return }
        reminders[i].done.toggle(); reminders[i].updatedAt = Date(); persist()
    }
    func snooze(_ r: Reminder, minutes: Int = 9) {
        guard let i = reminders.firstIndex(where: { $0.id == r.id }) else { return }
        reminders[i].date = Date().addingTimeInterval(Double(minutes) * 60)
        reminders[i].done = false; reminders[i].updatedAt = Date(); persist()
    }
    func delete(_ r: Reminder) { reminders.removeAll { $0.id == r.id }; persist() }

    // MARK: API

    private struct AuthResponse: Decodable { var ok: Bool?; var token: String?; var username: String?; var error: String? }
    private struct DataResponse: Decodable { var reminders: [Reminder]?; var updatedAt: Double?; var error: String? }
    private struct DataPayload: Encodable { var reminders: [Reminder] }

    private func request(_ path: String, method: String, body: Data? = nil, auth: Bool = false) async throws -> Data {
        var req = URLRequest(url: URL(string: apiBase + path)!)
        req.httpMethod = method
        req.timeoutInterval = 20
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        if auth, let token { req.setValue("Bearer \(token)", forHTTPHeaderField: "authorization") }
        req.httpBody = body
        let (data, _) = try await URLSession.shared.data(for: req)
        return data
    }

    func auth(username rawUser: String, password: String, register: Bool) async {
        let user = rawUser.trimmingCharacters(in: .whitespaces).lowercased()
        guard user.count >= 3 else { status = "usuario: minimo 3 letras"; return }
        guard password.count >= 6 else { status = "senha: minimo 6 caracteres"; return }
        busy = true; status = register ? "criando conta..." : "entrando..."
        defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["username": user, "password": password])
            let data = try await request(register ? "/register" : "/login", method: "POST", body: body)
            let resp = try JSONDecoder().decode(AuthResponse.self, from: data)
            guard let tok = resp.token, let name = resp.username else {
                status = resp.error ?? "nao deu, tenta de novo"; return
            }
            token = tok; username = name; guest = false
            UserDefaults.standard.set(name, forKey: "lembre.username")
            UserDefaults.standard.set(false, forKey: "lembre.guest")
            status = "ola, \(name) *"
            await pull(mergeLocal: true)
            schedulePush()
        } catch {
            status = "sem conexao com a nuvem, tenta de novo"
        }
    }

    func continueAsGuest() {
        guest = true
        UserDefaults.standard.set(true, forKey: "lembre.guest")
        status = "modo local: dados so neste iPhone"
    }

    func logout() {
        Task { _ = try? await request("/logout", method: "POST", auth: true) }
        token = nil; username = nil; guest = false
        UserDefaults.standard.removeObject(forKey: "lembre.username")
        UserDefaults.standard.set(false, forKey: "lembre.guest")
        status = "saiu. dados locais continuam aqui"
    }

    func pull(mergeLocal: Bool = false) async {
        guard loggedIn else { return }
        do {
            let data = try await request("/data", method: "GET", auth: true)
            let resp = try JSONDecoder.lembre.decode(DataResponse.self, from: data)
            if let remote = resp.reminders {
                if mergeLocal {
                    var merged = remote
                    for local in reminders {
                        if let i = merged.firstIndex(where: { $0.id == local.id }) {
                            if local.updatedAt > merged[i].updatedAt { merged[i] = local }
                        } else { merged.append(local) }
                    }
                    reminders = merged
                } else {
                    reminders = remote
                }
                persist(push: false)
                status = "sincronizado * \(reminders.count) lembretes"
            } else if let err = resp.error {
                status = err
            }
        } catch {
            status = "sync falhou, dados locais salvos"
        }
    }

    private func schedulePush() {
        pushTask?.cancel()
        pushTask = Task {
            try? await Task.sleep(nanoseconds: 800_000_000)
            guard !Task.isCancelled else { return }
            await pushNow()
        }
    }

    func pushNow() async {
        guard loggedIn else { return }
        do {
            let body = try JSONEncoder.lembre.encode(DataPayload(reminders: reminders))
            _ = try await request("/data", method: "PUT", body: body, auth: true)
            status = "salvo na nuvem *"
        } catch {
            status = "salvo local, nuvem depois"
        }
    }

    func syncNow() async {
        guard loggedIn else { status = "entra numa conta pra sincronizar"; return }
        busy = true; defer { busy = false }
        await pull(mergeLocal: true)
        await pushNow()
    }

    // MARK: Notificacoes locais

    func requestNotifications() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    private func scheduleNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for r in reminders where !r.done && r.date > Date() {
            let content = UNMutableNotificationContent()
            content.title = "[ Lembre ]"
            content.body = r.title
            content.sound = .default
            content.interruptionLevel = .timeSensitive
            let comps = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute], from: r.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: r.id, content: content, trigger: trigger))
        }
    }
}

// MARK: Fundo ASCII estatico (1x, custo zero)

enum Dust {
    static let text: String = {
        var lines: [String] = []
        for r in 0..<56 {
            var line = ""
            for c in 0..<44 {
                let h = (c * 17 + r * 29 + (c * r) % 11) % 31
                line.append(h == 0 ? "." : (h == 5 ? ":" : (h == 11 ? "+" : " ")))
            }
            lines.append(line)
        }
        return lines.joined(separator: "\n")
    }()
}

// MARK: Tela principal

struct ContentView: View {
    @StateObject private var store = Store()
    @State private var tab = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Text(Dust.text)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.white.opacity(0.05))
                .lineSpacing(2).fixedSize().allowsHitTesting(false)

            if !store.loggedIn && !store.guest {
                LoginView(store: store)
            } else {
                VStack(spacing: 0) {
                    header
                    Group {
                        if tab == 1 {
                            SettingsView(store: store)
                        } else if tab == 2 {
                            MakeView(store: store) { tab = 0 }
                        } else {
                            HomeView(store: store) { tab = 2 }
                        }
                    }
                    .frame(maxHeight: .infinity)
                    homeBar
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 10)
            }
        }
        .preferredColorScheme(.dark)
        .task {
            if store.loggedIn { await store.pull(mergeLocal: true) }
        }
    }

    private var header: some View {
        HStack {
            Button { withAnimation(.snappy(duration: 0.28)) { tab = 0 } } label: {
                Text("[LBR]")
                    .font(.system(size: 20, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16).frame(height: 44)
                    .liquidGlass(.capsule)
            }.buttonStyle(.plain)
            Spacer()
            if !store.status.isEmpty {
                Text(store.status)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            Button { withAnimation(.snappy(duration: 0.28)) { tab = 1 } } label: {
                ZStack(alignment: .bottomTrailing) {
                    Image(systemName: "person.crop.circle")
                        .font(.system(size: 24, weight: .light))
                        .foregroundStyle(.white.opacity(0.92))
                        .frame(width: 48, height: 48)
                        .liquidGlass(.circle)
                    Circle().fill(store.loggedIn ? accent : .red)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().strokeBorder(.black, lineWidth: 1.5))
                        .offset(x: 1, y: 1)
                }
            }.buttonStyle(.plain)
        }
    }

    private var homeBar: some View {
        HStack(spacing: 4) {
            ForEach(Array(["[HOME]", "[STNGS]", "[MAKE]"].enumerated()), id: \.offset) { i, label in
                Button { withAnimation(.snappy(duration: 0.28)) { tab = i } } label: {
                    Text(label)
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .foregroundStyle(tab == i ? .white : .white.opacity(0.45))
                        .frame(maxWidth: .infinity).frame(height: 48)
                        .liquidGlass(.capsule, tint: tab == i ? .white.opacity(0.35) : nil)
                }.buttonStyle(.plain)
            }
        }
        .padding(6)
        .liquidGlass(.capsule, interactive: false)
    }
}

// MARK: Login

struct LoginView: View {
    @ObservedObject var store: Store
    @State private var username = ""
    @State private var password = ""
    @State private var register = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("[ Lembre ]")
                .font(.system(size: 34, weight: .medium, design: .monospaced))
                .foregroundStyle(.white)
            Text("teus lembretes, salvos na nuvem")
                .font(.system(size: 13, design: .monospaced))
                .foregroundStyle(.white.opacity(0.5))

            VStack(spacing: 12) {
                TextField("usuario", text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 16, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18).frame(height: 54)
                    .liquidGlass(.rounded(19), interactive: false)
                SecureField("senha (min. 6)", text: $password)
                    .font(.system(size: 16, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18).frame(height: 54)
                    .liquidGlass(.rounded(19), interactive: false)
            }
            .padding(.top, 12)

            Button {
                Task { await store.auth(username: username, password: password, register: register) }
            } label: {
                Text(store.busy ? "[ ... ]" : (register ? "[ CRIAR CONTA ]" : "[ ENTRAR ]"))
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .liquidGlass(.capsule, tint: accent.opacity(0.9))
            }.buttonStyle(.plain).disabled(store.busy)

            Button {
                withAnimation(.snappy(duration: 0.28)) { register.toggle() }
            } label: {
                Text(register ? "ja tenho conta, entrar" : "primeira vez? criar conta")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.horizontal, 16).frame(height: 40)
                    .liquidGlass(.capsule)
            }.buttonStyle(.plain)

            if !store.status.isEmpty {
                Text(store.status)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(accent)
                    .multilineTextAlignment(.center)
            }

            Spacer()
            Button { store.continueAsGuest() } label: {
                Text("[ continuar sem conta ]")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.45))
                    .padding(.horizontal, 14).frame(height: 36)
                    .liquidGlass(.capsule)
            }.buttonStyle(.plain)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 16)
    }
}

// MARK: Home — relogio digital com segundos + lembretes reais

struct HomeView: View {
    @ObservedObject var store: Store
    var goMake: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                digitalClock.padding(.top, 18)
                if let next = store.next {
                    nextCard(next)
                    HStack(spacing: 12) {
                        glassButton("[FEITO]", tint: accent.opacity(0.85), dark: true) { store.toggle(next) }
                        glassButton("[SNOOZE 9]", tint: nil, dark: false) { store.snooze(next) }
                    }
                } else {
                    emptyCard
                }
                ForEach(store.reminders.filter { $0.id != store.next?.id }) { r in
                    row(r)
                }
                Color.clear.frame(height: 8)
            }
        }
    }

    private var digitalClock: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let c = Calendar.current.dateComponents([.hour, .minute, .second, .weekday, .day, .month], from: context.date)
            VStack(spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0))
                        .font(.system(size: 68, weight: .light, design: .rounded))
                        .foregroundStyle(.white)
                    Text(String(format: "%02d", c.second ?? 0))
                        .font(.system(size: 26, weight: .light, design: .monospaced))
                        .foregroundStyle(accent)
                }
                Text(dayLabel(weekday: c.weekday ?? 1, day: c.day ?? 1, month: c.month ?? 1))
                    .font(.system(size: 12, design: .monospaced))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
    }

    private func dayLabel(weekday: Int, day: Int, month: Int) -> String {
        let names = ["", "DOMINGO", "SEGUNDA", "TERCA", "QUARTA", "QUINTA", "SEXTA", "SABADO"]
        return "\(names[min(max(weekday, 1), 7)]) · \(day)/\(month)"
    }

    private func nextCard(_ r: Reminder) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "cube")
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .liquidGlass(.rounded(19), tint: palette[r.color % palette.count].opacity(0.4))
            VStack(alignment: .leading, spacing: 3) {
                Text("NEXT").font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.6).foregroundStyle(accent)
                Text(r.title).font(.system(size: 17, weight: .medium)).foregroundStyle(.white)
                Text(timeLabel(r.date)).font(.system(size: 13)).foregroundStyle(.white.opacity(0.55))
            }
            Spacer()
            Text(shortTime(r.date))
                .font(.system(size: 20, weight: .light, design: .rounded))
                .foregroundStyle(.white)
        }
        .padding(16)
        .liquidGlass(.rounded(26), interactive: false)
    }

    private var emptyCard: some View {
        Button { goMake() } label: {
            VStack(spacing: 6) {
                Text("nada agendado.").font(.system(size: 17, weight: .medium)).foregroundStyle(.white)
                Text("[ + ] criar o primeiro").font(.system(size: 12, design: .monospaced)).foregroundStyle(accent)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 26)
            .liquidGlass(.rounded(26))
        }.buttonStyle(.plain)
    }

    private func row(_ r: Reminder) -> some View {
        HStack(spacing: 12) {
            Button { store.toggle(r) } label: {
                Image(systemName: r.done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .light))
                    .foregroundStyle(r.done ? accent : .white.opacity(0.6))
                    .frame(width: 40, height: 40)
                    .liquidGlass(.circle, tint: r.done ? accent.opacity(0.35) : nil)
            }.buttonStyle(.plain)
            RoundedRectangle(cornerRadius: 2)
                .fill(palette[r.color % palette.count]).frame(width: 3, height: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(r.title).font(.system(size: 16))
                    .foregroundStyle(.white.opacity(r.done ? 0.4 : 0.92))
                    .strikethrough(r.done, color: accent)
                Text(timeLabel(r.date)).font(.system(size: 12)).foregroundStyle(.white.opacity(0.45))
            }
            Spacer()
            Text(shortTime(r.date)).font(.system(size: 15, design: .monospaced))
                .foregroundStyle(.white.opacity(0.55))
            Button { store.delete(r) } label: {
                Text("[x]").font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(width: 38, height: 38)
                    .liquidGlass(.circle)
            }.buttonStyle(.plain)
        }
        .padding(.horizontal, 12).frame(height: 60)
        .liquidGlass(.rounded(19), interactive: false)
    }

    private func glassButton(_ label: String, tint: Color?, dark: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(dark ? .black : .white)
                .frame(maxWidth: .infinity).frame(height: 50)
                .liquidGlass(.capsule, tint: tint)
        }.buttonStyle(.plain)
    }

    private func shortTime(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
    private func timeLabel(_ d: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(d) { return "hoje" }
        if cal.isDateInTomorrow(d) { return "amanha" }
        let c = cal.dateComponents([.day, .month], from: d)
        return "\(c.day ?? 1)/\(c.month ?? 1)"
    }
}

// MARK: Make — criar lembrete de verdade

struct MakeView: View {
    @ObservedObject var store: Store
    var done: () -> Void
    @State private var title = ""
    @State private var date = Date().addingTimeInterval(3600)
    @State private var color = 0

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Text("[MAKE]").font(.system(size: 22, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white).padding(.top, 18)
                TextField("o que lembrar?", text: $title)
                    .font(.system(size: 17)).foregroundStyle(.white)
                    .padding(.horizontal, 18).frame(height: 56)
                    .liquidGlass(.rounded(19), interactive: false)

                DatePicker("quando", selection: $date, in: Date()...)
                    .datePickerStyle(.compact)
                    .colorScheme(.dark)
                    .tint(accent)
                    .padding(12)
                    .liquidGlass(.rounded(22), interactive: false)

                HStack(spacing: 10) {
                    ForEach(palette.indices, id: \.self) { i in
                        Button { withAnimation(.snappy(duration: 0.25)) { color = i } } label: {
                            Circle().fill(palette[i]).frame(width: 30, height: 30)
                                .overlay(Circle().strokeBorder(.white, lineWidth: color == i ? 2 : 0))
                                .frame(width: 40, height: 40)
                                .liquidGlass(.circle, tint: color == i ? palette[i].opacity(0.45) : nil)
                        }.buttonStyle(.plain)
                    }
                }

                Button {
                    let name = title.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else { return }
                    store.requestNotifications()
                    store.add(Reminder(title: name, date: date, color: color))
                    title = ""
                    done()
                } label: {
                    Text("[ SALVAR LEMBRETE ]")
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity).frame(height: 54)
                        .liquidGlass(.capsule, tint: accent.opacity(0.9))
                }.buttonStyle(.plain)
                .opacity(title.trimmingCharacters(in: .whitespaces).isEmpty ? 0.45 : 1)

                Text(store.loggedIn ? "salva local + nuvem da tua conta" : "salva so neste iPhone (sem conta)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.45))
            }
        }
    }
}

// MARK: Settings

struct SettingsView: View {
    @ObservedObject var store: Store

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text("[STNGS]").font(.system(size: 22, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white).padding(.top, 18)

                VStack(alignment: .leading, spacing: 4) {
                    Text("CONTA").font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(1.6).foregroundStyle(accent)
                    Text(store.username.map { "@\($0)" } ?? "sem conta (local)")
                        .font(.system(size: 17, weight: .medium)).foregroundStyle(.white)
                    Text(store.loggedIn ? "dados sincronizados na Cloudflare" : "dados so neste aparelho")
                        .font(.system(size: 12)).foregroundStyle(.white.opacity(0.5))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .liquidGlass(.rounded(22), interactive: false)

                if store.loggedIn {
                    settingButton("[ SINCRONIZAR AGORA ]", tint: accent.opacity(0.85), dark: true) {
                        Task { await store.syncNow() }
                    }
                    settingButton("[ SAIR DA CONTA ]", tint: nil, dark: false) { store.logout() }
                } else {
                    settingButton("[ ENTRAR / CRIAR CONTA ]", tint: accent.opacity(0.85), dark: true) {
                        store.guest = false
                        UserDefaults.standard.set(false, forKey: "lembre.guest")
                    }
                }

                settingButton("[ PERMITIR NOTIFICACOES ]", tint: nil, dark: false) {
                    store.requestNotifications()
                }

                if !store.status.isEmpty {
                    Text(store.status).font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(accent)
                }

                Text("[LBR] LEMBRE · 3.0\nfeito pra lembrar.")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.35))
                    .padding(.top, 10)
            }
        }
    }

    private func settingButton(_ label: String, tint: Color?, dark: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(dark ? .black : .white)
                .frame(maxWidth: .infinity).frame(height: 52)
                .liquidGlass(.capsule, tint: tint)
        }.buttonStyle(.plain)
    }
}

#Preview { ContentView() }

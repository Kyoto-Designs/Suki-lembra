import SwiftUI
import Combine
import UserNotifications
import ActivityKit
#if canImport(UIKit)
import UIKit
#endif

// MARK: - [ Lembre ] 3.1 — perfil, 5 idiomas, notificacao de feito,
// mais configs, animacoes leves, Live Activity. Login + MAKE (favoritos
// do Pan) mantidos; tudo botao Liquid Glass oficial.
// Performance: relogio 1x/s (so texto), fundo ASCII estatico 1x,
// animacoes so transform/opacity, sync so quando muda. Nada por frame.
// Backend: Cloudflare Pages + KV (lembre-api.pages.dev). Perfil/configs
// ficam locais (backend guarda so lembretes) — honesto na tela.

private let apiBase = "https://lembre-api.pages.dev"

private let palette: [Color] = [
    Color(red: 0.71, green: 0.95, blue: 0.42), // #B4F36A
    Color(red: 0.56, green: 0.66, blue: 1.0),
    Color(red: 0.91, green: 0.66, blue: 0.79),
    Color(red: 0.90, green: 0.72, blue: 0.48),
    Color(red: 0.60, green: 0.57, blue: 0.91),
    Color(red: 0.45, green: 0.79, blue: 0.75),
    Color(red: 0.89, green: 0.50, blue: 0.50),
    Color(red: 0.76, green: 0.76, blue: 0.76),
]

// MARK: Idiomas PT / EN / DE / IT / ES

enum Lang: String, CaseIterable {
    case pt, en, de, it, es
    var label: String { rawValue.uppercased() }
    var flagName: String {
        switch self {
        case .pt: return "Portugues"
        case .en: return "English"
        case .de: return "Deutsch"
        case .it: return "Italiano"
        case .es: return "Espanol"
        }
    }
}

enum L {
    static func t(_ key: String, _ lang: Lang) -> String {
        dict[key]?[lang.rawValue] ?? dict[key]?["pt"] ?? key
    }
    static func weekdays(_ lang: Lang) -> [String] {
        switch lang {
        case .pt: return ["", "DOMINGO", "SEGUNDA", "TERCA", "QUARTA", "QUINTA", "SEXTA", "SABADO"]
        case .en: return ["", "SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"]
        case .de: return ["", "SONNTAG", "MONTAG", "DIENSTAG", "MITTWOCH", "DONNERSTAG", "FREITAG", "SAMSTAG"]
        case .it: return ["", "DOMENICA", "LUNEDI", "MARTEDI", "MERCOLEDI", "GIOVEDI", "VENERDI", "SABATO"]
        case .es: return ["", "DOMINGO", "LUNES", "MARTES", "MIERCOLES", "JUEVES", "VIERNES", "SABADO"]
        }
    }
    private static let dict: [String: [String: String]] = [
        "tagline": ["pt": "teus lembretes, salvos na nuvem", "en": "your reminders, saved in the cloud", "de": "deine Erinnerungen, in der Cloud gespeichert", "it": "i tuoi promemoria, salvati nel cloud", "es": "tus recordatorios, guardados en la nube"],
        "user": ["pt": "usuario", "en": "username", "de": "Benutzername", "it": "nome utente", "es": "usuario"],
        "pass": ["pt": "senha (min. 6)", "en": "password (min. 6)", "de": "Passwort (min. 6)", "it": "password (min. 6)", "es": "contrasena (min. 6)"],
        "enter": ["pt": "[ ENTRAR ]", "en": "[ LOG IN ]", "de": "[ ANMELDEN ]", "it": "[ ACCEDI ]", "es": "[ ENTRAR ]"],
        "create": ["pt": "[ CRIAR CONTA ]", "en": "[ CREATE ACCOUNT ]", "de": "[ KONTO ERSTELLEN ]", "it": "[ CREA ACCOUNT ]", "es": "[ CREAR CUENTA ]"],
        "haveAccount": ["pt": "ja tenho conta, entrar", "en": "I have an account, log in", "de": "Ich habe ein Konto, anmelden", "it": "ho gia un account, accedi", "es": "ya tengo cuenta, entrar"],
        "firstTime": ["pt": "primeira vez? criar conta", "en": "first time? create account", "de": "erstes Mal? Konto erstellen", "it": "prima volta? crea account", "es": "primera vez? crear cuenta"],
        "guest": ["pt": "[ continuar sem conta ]", "en": "[ continue without account ]", "de": "[ ohne Konto weiter ]", "it": "[ continua senza account ]", "es": "[ continuar sin cuenta ]"],
        "next": ["pt": "NEXT", "en": "NEXT", "de": "NAECHSTE", "it": "PROSSIMO", "es": "SIGUIENTE"],
        "nothing": ["pt": "nada agendado.", "en": "nothing scheduled.", "de": "nichts geplant.", "it": "niente in programma.", "es": "nada programado."],
        "createFirst": ["pt": "[ + ] criar o primeiro", "en": "[ + ] create the first", "de": "[ + ] erste erstellen", "it": "[ + ] crea il primo", "es": "[ + ] crear el primero"],
        "doneBtn": ["pt": "[FEITO]", "en": "[DONE]", "de": "[FERTIG]", "it": "[FATTO]", "es": "[HECHO]"],
        "today": ["pt": "hoje", "en": "today", "de": "heute", "it": "oggi", "es": "hoy"],
        "tomorrow": ["pt": "amanha", "en": "tomorrow", "de": "morgen", "it": "domani", "es": "manana"],
        "yesterday": ["pt": "ontem", "en": "yesterday", "de": "gestern", "it": "ieri", "es": "ayer"],
        "what": ["pt": "o que lembrar?", "en": "what to remember?", "de": "was merken?", "it": "cosa ricordare?", "es": "que recordar?"],
        "note": ["pt": "nota (opcional)", "en": "note (optional)", "de": "Notiz (optional)", "it": "nota (opzionale)", "es": "nota (opcional)"],
        "when": ["pt": "quando", "en": "when", "de": "wann", "it": "quando", "es": "cuando"],
        "save": ["pt": "[ SALVAR LEMBRETE ]", "en": "[ SAVE REMINDER ]", "de": "[ ERINNERUNG SPEICHERN ]", "it": "[ SALVA PROMEMORIA ]", "es": "[ GUARDAR RECORDATORIO ]"],
        "saveCloud": ["pt": "salva local + nuvem da tua conta", "en": "saves local + your cloud account", "de": "speichert lokal + Cloud-Konto", "it": "salva locale + cloud del tuo account", "es": "guarda local + nube de tu cuenta"],
        "saveLocal": ["pt": "salva so neste iPhone (sem conta)", "en": "saves only on this iPhone (no account)", "de": "speichert nur auf diesem iPhone", "it": "salva solo su questo iPhone", "es": "guarda solo en este iPhone"],
        "profile": ["pt": "PERFIL", "en": "PROFILE", "de": "PROFIL", "it": "PROFILO", "es": "PERFIL"],
        "displayName": ["pt": "nome de exibicao", "en": "display name", "de": "Anzeigename", "it": "nome visualizzato", "es": "nombre visible"],
        "bio": ["pt": "frase / bio curta", "en": "short phrase / bio", "de": "kurzer Spruch / Bio", "it": "frase / bio breve", "es": "frase / bio corta"],
        "avatar": ["pt": "avatar", "en": "avatar", "de": "Avatar", "it": "avatar", "es": "avatar"],
        "accent": ["pt": "cor de destaque", "en": "accent color", "de": "Akzentfarbe", "it": "colore accento", "es": "color de acento"],
        "language": ["pt": "IDIOMA", "en": "LANGUAGE", "de": "SPRACHE", "it": "LINGUA", "es": "IDIOMA"],
        "notifs": ["pt": "NOTIFICACOES", "en": "NOTIFICATIONS", "de": "MITTEILUNGEN", "it": "NOTIFICHE", "es": "NOTIFICACIONES"],
        "notifyDone": ["pt": "avisar quando feito", "en": "notify when done", "de": "melden wenn fertig", "it": "avvisa quando fatto", "es": "avisar cuando hecho"],
        "sound": ["pt": "som", "en": "sound", "de": "Ton", "it": "suono", "es": "sonido"],
        "badge": ["pt": "badge no icone", "en": "icon badge", "de": "Badge am Symbol", "it": "badge sull'icona", "es": "badge en el icono"],
        "allowNotif": ["pt": "[ PERMITIR NOTIFICACOES ]", "en": "[ ALLOW NOTIFICATIONS ]", "de": "[ MITTEILUNGEN ERLAUBEN ]", "it": "[ CONSENTI NOTIFICHE ]", "es": "[ PERMITIR NOTIFICACIONES ]"],
        "appearance": ["pt": "APARENCIA", "en": "APPEARANCE", "de": "AUSSEHEN", "it": "ASPETTO", "es": "APARIENCIA"],
        "animations": ["pt": "animacoes", "en": "animations", "de": "Animationen", "it": "animazioni", "es": "animaciones"],
        "haptics": ["pt": "vibracao (haptics)", "en": "haptics", "de": "Haptik", "it": "vibrazione", "es": "vibracion"],
        "showSeconds": ["pt": "segundos no relogio", "en": "clock seconds", "de": "Sekunden in der Uhr", "it": "secondi nell'orologio", "es": "segundos en el reloj"],
        "hour24": ["pt": "formato 24h", "en": "24h format", "de": "24h-Format", "it": "formato 24h", "es": "formato 24h"],
        "dust": ["pt": "poeira ASCII", "en": "ASCII dust", "de": "ASCII-Staub", "it": "polvere ASCII", "es": "polvo ASCII"],
        "off": ["pt": "off", "en": "off", "de": "aus", "it": "off", "es": "off"],
        "low": ["pt": "leve", "en": "low", "de": "leicht", "it": "leggera", "es": "leve"],
        "high": ["pt": "forte", "en": "high", "de": "stark", "it": "forte", "es": "fuerte"],
        "behavior": ["pt": "COMPORTAMENTO", "en": "BEHAVIOR", "de": "VERHALTEN", "it": "COMPORTAMENTO", "es": "COMPORTAMIENTO"],
        "snoozeMin": ["pt": "snooze (min)", "en": "snooze (min)", "de": "Snooze (Min)", "it": "snooze (min)", "es": "snooze (min)"],
        "showDone": ["pt": "mostrar feitos", "en": "show done", "de": "Fertige zeigen", "it": "mostra fatti", "es": "mostrar hechos"],
        "liveAuto": ["pt": "Live Activity automatica", "en": "auto Live Activity", "de": "Live Activity automatisch", "it": "Live Activity automatica", "es": "Live Activity automatica"],
        "account": ["pt": "CONTA", "en": "ACCOUNT", "de": "KONTO", "it": "ACCOUNT", "es": "CUENTA"],
        "syncNow": ["pt": "[ SINCRONIZAR AGORA ]", "en": "[ SYNC NOW ]", "de": "[ JETZT SYNCHRONISIEREN ]", "it": "[ SINCRONIZZA ORA ]", "es": "[ SINCRONIZAR AHORA ]"],
        "logout": ["pt": "[ SAIR DA CONTA ]", "en": "[ LOG OUT ]", "de": "[ ABMELDEN ]", "it": "[ ESCI ]", "es": "[ SALIR ]"],
        "loginBtn": ["pt": "[ ENTRAR / CRIAR CONTA ]", "en": "[ LOG IN / CREATE ACCOUNT ]", "de": "[ ANMELDEN / KONTO ]", "it": "[ ACCEDI / CREA ACCOUNT ]", "es": "[ ENTRAR / CREAR CUENTA ]"],
        "noAccount": ["pt": "sem conta (local)", "en": "no account (local)", "de": "kein Konto (lokal)", "it": "nessun account (locale)", "es": "sin cuenta (local)"],
        "cloudData": ["pt": "dados sincronizados na Cloudflare", "en": "data synced on Cloudflare", "de": "Daten auf Cloudflare synchronisiert", "it": "dati sincronizzati su Cloudflare", "es": "datos sincronizados en Cloudflare"],
        "localData": ["pt": "dados so neste aparelho", "en": "data only on this device", "de": "Daten nur auf diesem Geraet", "it": "dati solo su questo dispositivo", "es": "datos solo en este dispositivo"],
        "profileLocal": ["pt": "perfil/configs ficam neste aparelho", "en": "profile/settings stay on this device", "de": "Profil/Einstellungen bleiben hier", "it": "profilo/impostazioni restano qui", "es": "perfil/ajustes quedan aqui"],
        "quick": ["pt": "rapido", "en": "quick", "de": "schnell", "it": "rapido", "es": "rapido"],
        "in5": ["pt": "+5 min", "en": "+5 min", "de": "+5 Min", "it": "+5 min", "es": "+5 min"],
        "in1h": ["pt": "+1 hora", "en": "+1 hour", "de": "+1 Stunde", "it": "+1 ora", "es": "+1 hora"],
        "tomorrow9": ["pt": "amanha 9h", "en": "tomorrow 9am", "de": "morgen 9 Uhr", "it": "domani 9", "es": "manana 9h"],
        "icon": ["pt": "icone", "en": "icon", "de": "Symbol", "it": "icona", "es": "icono"],
        "color": ["pt": "cor", "en": "color", "de": "Farbe", "it": "colore", "es": "color"],
        "liveStart": ["pt": "[ LIVE ]", "en": "[ LIVE ]", "de": "[ LIVE ]", "it": "[ LIVE ]", "es": "[ LIVE ]"],
        "taskDone": ["pt": "feito", "en": "done", "de": "fertig", "it": "fatto", "es": "hecho"],
        "saved": ["pt": "salvo", "en": "saved", "de": "gespeichert", "it": "salvato", "es": "guardado"],
        "deleted": ["pt": "apagado", "en": "deleted", "de": "geloescht", "it": "eliminato", "es": "eliminado"],
        "snoozed": ["pt": "snooze", "en": "snoozed", "de": "Snooze", "it": "snooze", "es": "snooze"],
        "morning": ["pt": "bom dia", "en": "good morning", "de": "guten Morgen", "it": "buongiorno", "es": "buenos dias"],
        "afternoon": ["pt": "boa tarde", "en": "good afternoon", "de": "guten Tag", "it": "buon pomeriggio", "es": "buenas tardes"],
        "evening": ["pt": "boa noite", "en": "good evening", "de": "guten Abend", "it": "buonasera", "es": "buenas noches"],
        "remaining": ["pt": "restam", "en": "left", "de": "uebrig", "it": "restano", "es": "quedan"],
        "allDone": ["pt": "tudo feito *", "en": "all done *", "de": "alles fertig *", "it": "tutto fatto *", "es": "todo hecho *"],
        "hello": ["pt": "ola", "en": "hi", "de": "hallo", "it": "ciao", "es": "hola"],
    ]
}

// MARK: Preferencias + perfil (locais, UserDefaults)

@MainActor
final class Prefs: ObservableObject {
    private let ud = UserDefaults.standard
    @Published var lang: Lang { didSet { ud.set(lang.rawValue, forKey: "lembre.lang") } }
    @Published var displayName: String { didSet { ud.set(displayName, forKey: "lembre.displayName") } }
    @Published var bio: String { didSet { ud.set(bio, forKey: "lembre.bio") } }
    @Published var avatar: String { didSet { ud.set(avatar, forKey: "lembre.avatar") } }
    @Published var accentIdx: Int { didSet { ud.set(accentIdx, forKey: "lembre.accentIdx") } }
    @Published var haptics: Bool { didSet { ud.set(haptics, forKey: "lembre.haptics") } }
    @Published var animations: Bool { didSet { ud.set(animations, forKey: "lembre.animations") } }
    @Published var showSeconds: Bool { didSet { ud.set(showSeconds, forKey: "lembre.showSeconds") } }
    @Published var hour24: Bool { didSet { ud.set(hour24, forKey: "lembre.hour24") } }
    @Published var snoozeMin: Int { didSet { ud.set(snoozeMin, forKey: "lembre.snoozeMin") } }
    @Published var notifyDone: Bool { didSet { ud.set(notifyDone, forKey: "lembre.notifyDone") } }
    @Published var soundOn: Bool { didSet { ud.set(soundOn, forKey: "lembre.soundOn") } }
    @Published var badgeOn: Bool { didSet { ud.set(badgeOn, forKey: "lembre.badgeOn") } }
    @Published var showDone: Bool { didSet { ud.set(showDone, forKey: "lembre.showDone") } }
    @Published var dust: Int { didSet { ud.set(dust, forKey: "lembre.dust") } }
    @Published var liveAuto: Bool { didSet { ud.set(liveAuto, forKey: "lembre.liveAuto") } }

    init() {
        let d = UserDefaults.standard
        lang = Lang(rawValue: d.string(forKey: "lembre.lang") ?? "pt") ?? .pt
        displayName = d.string(forKey: "lembre.displayName") ?? ""
        bio = d.string(forKey: "lembre.bio") ?? ""
        avatar = d.string(forKey: "lembre.avatar") ?? "person.crop.circle"
        accentIdx = d.object(forKey: "lembre.accentIdx") as? Int ?? 0
        haptics = d.object(forKey: "lembre.haptics") as? Bool ?? true
        animations = d.object(forKey: "lembre.animations") as? Bool ?? true
        showSeconds = d.object(forKey: "lembre.showSeconds") as? Bool ?? true
        hour24 = d.object(forKey: "lembre.hour24") as? Bool ?? true
        snoozeMin = d.object(forKey: "lembre.snoozeMin") as? Int ?? 9
        notifyDone = d.object(forKey: "lembre.notifyDone") as? Bool ?? true
        soundOn = d.object(forKey: "lembre.soundOn") as? Bool ?? true
        badgeOn = d.object(forKey: "lembre.badgeOn") as? Bool ?? true
        showDone = d.object(forKey: "lembre.showDone") as? Bool ?? true
        dust = d.object(forKey: "lembre.dust") as? Int ?? 1
        liveAuto = d.object(forKey: "lembre.liveAuto") as? Bool ?? false
    }

    var accent: Color { palette[((accentIdx % palette.count) + palette.count) % palette.count] }
    var anim: Animation? { animations ? .snappy(duration: 0.32) : nil }
    func t(_ key: String) -> String { L.t(key, lang) }
    func buzz(success: Bool = false) {
        guard haptics else { return }
        #if canImport(UIKit)
        if success {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        #endif
    }
}

let avatarSymbols = ["person.crop.circle", "star.fill", "heart.fill", "moon.fill",
                     "bolt.fill", "leaf.fill", "gamecontroller.fill", "music.note",
                     "book.fill", "cup.and.saucer.fill", "cat.fill", "sparkles"]
let reminderIcons = ["cube", "star", "heart", "book", "music.note",
                     "gamecontroller", "cup.and.saucer", "bolt"]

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

struct PressStyle: ButtonStyle {
    var enabled: Bool = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(enabled && configuration.isPressed ? 0.965 : 1)
            .animation(enabled ? .spring(response: 0.28, dampingFraction: 0.7) : nil,
                       value: configuration.isPressed)
    }
}

// MARK: Modelo (compativel com dados 3.0: campos novos com decodeIfPresent)

struct Reminder: Codable, Identifiable, Equatable {
    var id: String = UUID().uuidString
    var title: String
    var note: String = ""
    var date: Date
    var done: Bool = false
    var color: Int = 0
    var icon: String = "cube"
    var updatedAt: Date = Date()

    init(id: String = UUID().uuidString, title: String, note: String = "",
         date: Date, done: Bool = false, color: Int = 0,
         icon: String = "cube", updatedAt: Date = Date()) {
        self.id = id; self.title = title; self.note = note; self.date = date
        self.done = done; self.color = color; self.icon = icon; self.updatedAt = updatedAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, note, date, done, color, icon, updatedAt
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        title = try c.decode(String.self, forKey: .title)
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        date = try c.decode(Date.self, forKey: .date)
        done = try c.decodeIfPresent(Bool.self, forKey: .done) ?? false
        color = try c.decodeIfPresent(Int.self, forKey: .color) ?? 0
        icon = try c.decodeIfPresent(String.self, forKey: .icon) ?? "cube"
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
    }
}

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

// MARK: Live Activity (atributos compartilhados com a extensao)

struct LembreAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var title: String
        var time: String
        var done: Bool
    }
    var appName: String
}

// MARK: Delegate de notificacoes — banner mesmo com app aberto + acoes

final class NotifDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotifDelegate()
    weak var store: Store?

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        // Antes faltava isto: com o app aberto a notificacao sumia.
        return [.banner, .list, .sound, .badge]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let id = response.notification.request.identifier
        guard !id.hasPrefix("done-") else { return }
        let action = response.actionIdentifier
        await MainActor.run {
            guard let store, let r = store.reminders.first(where: { $0.id == id }) else { return }
            if action == "LEMBRE_DONE" {
                if !r.done { store.toggle(r) }
            } else if action == "LEMBRE_SNOOZE" {
                store.snooze(r)
            }
        }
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
    @Published var toast: String? = nil
    @Published var celebrate = 0

    weak var prefs: Prefs?
    private var toastTask: Task<Void, Never>?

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
    var doneCount: Int { reminders.filter { $0.done }.count }
    var pendingCount: Int { reminders.filter { !$0.done }.count }

    private func sort() { reminders.sort { $0.date < $1.date } }

    func showToast(_ text: String) {
        toast = text
        toastTask?.cancel()
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            guard !Task.isCancelled else { return }
            toast = nil
        }
    }

    private func persist(push: Bool = true) {
        sort()
        if let data = try? JSONEncoder.lembre.encode(reminders) {
            try? data.write(to: fileURL, options: .atomic)
        }
        scheduleNotifications()
        updateBadge()
        if push && loggedIn { schedulePush() }
    }

    func add(_ r: Reminder) {
        reminders.append(r); persist()
        prefs?.buzz()
        showToast("[ * ] \(prefs?.t("saved") ?? "salvo"): \(r.title)")
        if prefs?.liveAuto == true { startLive() }
    }

    func toggle(_ r: Reminder) {
        guard let i = reminders.firstIndex(where: { $0.id == r.id }) else { return }
        reminders[i].done.toggle(); reminders[i].updatedAt = Date()
        let nowDone = reminders[i].done
        let title = reminders[i].title
        persist()
        if nowDone {
            celebrate += 1
            prefs?.buzz(success: true)
            showToast("[ ✓ ] \(prefs?.t("taskDone") ?? "feito"): \(title)")
            if prefs?.notifyDone != false { notifyDoneNow(title: title) }
            endLive(doneTitle: title)
        } else {
            prefs?.buzz()
        }
    }

    func snooze(_ r: Reminder, minutes: Int? = nil) {
        guard let i = reminders.firstIndex(where: { $0.id == r.id }) else { return }
        let mins = minutes ?? prefs?.snoozeMin ?? 9
        reminders[i].date = Date().addingTimeInterval(Double(mins) * 60)
        reminders[i].done = false; reminders[i].updatedAt = Date(); persist()
        prefs?.buzz()
        showToast("[ z ] \(prefs?.t("snoozed") ?? "snooze") \(mins) min: \(reminders[i].title)")
        updateLive()
    }

    func delete(_ r: Reminder) {
        reminders.removeAll { $0.id == r.id }; persist()
        prefs?.buzz()
        showToast("[ x ] \(prefs?.t("deleted") ?? "apagado"): \(r.title)")
        updateLive()
    }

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
            status = "\(prefs?.t("hello") ?? "ola"), \(name) *"
            prefs?.buzz(success: true)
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

    // MARK: Notificacoes locais (+ banner em foreground + acoes)

    func setupNotifications() {
        let center = UNUserNotificationCenter.current()
        NotifDelegate.shared.store = self
        center.delegate = NotifDelegate.shared
        let done = UNNotificationAction(identifier: "LEMBRE_DONE",
                                        title: prefs?.t("doneBtn") ?? "[FEITO]", options: [])
        let snooze = UNNotificationAction(identifier: "LEMBRE_SNOOZE",
                                          title: "[SNOOZE \(prefs?.snoozeMin ?? 9)]", options: [])
        let cat = UNNotificationCategory(identifier: "LEMBRE", actions: [done, snooze],
                                         intentIdentifiers: [], options: [])
        center.setNotificationCategories([cat])
    }

    func requestNotifications() {
        setupNotifications()
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func reschedule() { persist(push: false) }

    private func scheduleNotifications() {
        let center = UNUserNotificationCenter.current()
        // Sincrono de proposito: remover async poderia apagar as novas.
        center.removeAllPendingNotificationRequests()
        for r in reminders where !r.done && r.date > Date() {
            let content = UNMutableNotificationContent()
            content.title = "[ Lembre ]"
            content.body = r.title
            if !r.note.isEmpty { content.subtitle = r.note }
            if prefs?.soundOn != false { content.sound = .default }
            content.interruptionLevel = .timeSensitive
            content.categoryIdentifier = "LEMBRE"
            content.threadIdentifier = "lembre"
            let comps = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute, .second], from: r.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: r.id, content: content, trigger: trigger))
        }
    }

    private func notifyDoneNow(title: String) {
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = "[ Lembre ] ✓ \(prefs?.t("taskDone") ?? "feito")"
        content.body = title
        if prefs?.soundOn != false { content.sound = .default }
        content.interruptionLevel = .timeSensitive
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        center.add(UNNotificationRequest(identifier: "done-\(UUID().uuidString)",
                                         content: content, trigger: trigger))
    }

    private func updateBadge() {
        let count = (prefs?.badgeOn == false) ? 0 : pendingCount
        UNUserNotificationCenter.current().setBadgeCount(count) { _ in }
    }

    // MARK: Live Activity (Dynamic Island / tela bloqueada)

    private func liveState(doneTitle: String? = nil) -> LembreAttributes.ContentState? {
        if let doneTitle {
            return .init(title: doneTitle, time: "✓", done: true)
        }
        guard let n = next else { return nil }
        let c = Calendar.current.dateComponents([.hour, .minute], from: n.date)
        return .init(title: n.title,
                     time: String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0),
                     done: false)
    }

    func startLive() {
        guard #available(iOS 16.2, *) else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            showToast("Live Activity desligada nos Ajustes do iOS"); return
        }
        guard let state = liveState() else {
            showToast(prefs?.t("nothing") ?? "nada agendado."); return
        }
        Task {
            for a in Activity<LembreAttributes>.activities { await a.end(nil, dismissalPolicy: .immediate) }
            do {
                _ = try Activity.request(attributes: LembreAttributes(appName: "[ Lembre ]"),
                                         content: ActivityContent(state: state, staleDate: nil),
                                         pushType: nil)
                showToast("[ LIVE ] \(state.title) · \(state.time)")
            } catch {
                showToast("Live Activity nao iniciou")
            }
        }
    }

    func updateLive() {
        guard #available(iOS 16.2, *) else { return }
        guard let state = liveState() else { endLive(); return }
        Task {
            for a in Activity<LembreAttributes>.activities {
                await a.update(ActivityContent(state: state, staleDate: nil))
            }
        }
    }

    func endLive(doneTitle: String? = nil) {
        guard #available(iOS 16.2, *) else { return }
        Task {
            for a in Activity<LembreAttributes>.activities {
                if let doneTitle, let state = liveState(doneTitle: doneTitle) {
                    await a.end(ActivityContent(state: state, staleDate: nil),
                                dismissalPolicy: .after(Date().addingTimeInterval(4)))
                } else {
                    await a.end(nil, dismissalPolicy: .immediate)
                }
            }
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

// MARK: Celebracao ASCII leve (so transform/opacity, 1x por feito)

struct BurstView: View {
    var accent: Color
    @State private var go = false
    private let chars = ["*", "+", ".", ":", "*", "+", "#", "."]
    var body: some View {
        ZStack {
            ForEach(0..<20, id: \.self) { i in
                let angle = Double(i) / 20.0 * 2 * .pi
                let dist: CGFloat = 70 + CGFloat((i * 37) % 60)
                Text(chars[i % chars.count])
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(i % 3 == 0 ? .white : accent)
                    .offset(x: go ? cos(angle) * dist : 0,
                            y: go ? sin(angle) * dist - 40 : 0)
                    .opacity(go ? 0 : 1)
                    .animation(.easeOut(duration: 0.9).delay(Double(i % 5) * 0.03), value: go)
            }
        }
        .allowsHitTesting(false)
        .onAppear { go = true }
    }
}

// MARK: Tela principal

struct ContentView: View {
    @StateObject private var store = Store()
    @StateObject private var prefs = Prefs()
    @State private var tab = 0
    @State private var burstID = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if prefs.dust > 0 {
                Text(Dust.text)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.white.opacity(prefs.dust == 1 ? 0.05 : 0.11))
                    .lineSpacing(2).fixedSize().allowsHitTesting(false)
            }

            if !store.loggedIn && !store.guest {
                LoginView(store: store, prefs: prefs)
                    .transition(.opacity)
            } else {
                VStack(spacing: 0) {
                    header
                    Group {
                        if tab == 1 {
                            SettingsView(store: store, prefs: prefs)
                        } else if tab == 2 {
                            MakeView(store: store, prefs: prefs) {
                                withAnimation(prefs.anim) { tab = 0 }
                            }
                        } else {
                            HomeView(store: store, prefs: prefs) {
                                withAnimation(prefs.anim) { tab = 2 }
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                    homeBar
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 10)
            }

            if burstID > 0 && prefs.animations {
                BurstView(accent: prefs.accent)
                    .id(burstID)
                    .offset(y: 60)
            }

            if let toast = store.toast {
                VStack {
                    Spacer()
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(prefs.accent)
                        Text(toast)
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white).lineLimit(1)
                    }
                    .padding(.horizontal, 18).frame(height: 46)
                    .liquidGlass(.capsule, tint: prefs.accent.opacity(0.3), interactive: false)
                    .padding(.bottom, 92)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .animation(prefs.anim, value: store.toast)
        .animation(prefs.anim, value: tab)
        .preferredColorScheme(.dark)
        .onAppear {
            store.prefs = prefs
            store.setupNotifications()
        }
        .onChange(of: store.celebrate) { _, new in
            burstID = new
            Task {
                try? await Task.sleep(nanoseconds: 1_100_000_000)
                if burstID == new { burstID = 0 }
            }
        }
        .onChange(of: prefs.lang) { _, _ in
            store.setupNotifications()
            store.reschedule()
        }
        .task {
            store.prefs = prefs
            if store.loggedIn { await store.pull(mergeLocal: true) }
        }
    }

    private var header: some View {
        HStack {
            Button { withAnimation(prefs.anim) { tab = 0 }; prefs.buzz() } label: {
                Text("[LBR]")
                    .font(.system(size: 20, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16).frame(height: 44)
                    .liquidGlass(.capsule)
            }.buttonStyle(PressStyle(enabled: prefs.animations))
            Spacer()
            if !store.status.isEmpty {
                Text(store.status)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            Button { withAnimation(prefs.anim) { tab = 1 }; prefs.buzz() } label: {
                ZStack(alignment: .bottomTrailing) {
                    Image(systemName: prefs.avatar)
                        .font(.system(size: 24, weight: .light))
                        .foregroundStyle(prefs.accent)
                        .frame(width: 48, height: 48)
                        .liquidGlass(.circle, tint: prefs.accent.opacity(0.25))
                    Circle().fill(store.loggedIn ? prefs.accent : .red)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().strokeBorder(.black, lineWidth: 1.5))
                        .offset(x: 1, y: 1)
                }
            }.buttonStyle(PressStyle(enabled: prefs.animations))
        }
    }

    private var homeBar: some View {
        HStack(spacing: 4) {
            ForEach(Array(["[HOME]", "[STNGS]", "[MAKE]"].enumerated()), id: \.offset) { i, label in
                Button { withAnimation(prefs.anim) { tab = i }; prefs.buzz() } label: {
                    Text(label)
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .foregroundStyle(tab == i ? .white : .white.opacity(0.45))
                        .frame(maxWidth: .infinity).frame(height: 48)
                        .liquidGlass(.capsule, tint: tab == i ? prefs.accent.opacity(0.4) : nil)
                }.buttonStyle(PressStyle(enabled: prefs.animations))
            }
        }
        .padding(6)
        .liquidGlass(.capsule, interactive: false)
    }
}

// MARK: Login (favorito do Pan — mantido, + idiomas + entrada animada)

struct LoginView: View {
    @ObservedObject var store: Store
    @ObservedObject var prefs: Prefs
    @State private var username = ""
    @State private var password = ""
    @State private var register = false
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 6) {
                ForEach(Lang.allCases, id: \.self) { lang in
                    Button {
                        withAnimation(prefs.anim) { prefs.lang = lang }
                        prefs.buzz()
                    } label: {
                        Text(lang.label)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(prefs.lang == lang ? .black : .white.opacity(0.6))
                            .frame(width: 46, height: 34)
                            .liquidGlass(.capsule, tint: prefs.lang == lang ? prefs.accent.opacity(0.9) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
            Spacer()
            Text("[ Lembre ]")
                .font(.system(size: 34, weight: .medium, design: .monospaced))
                .foregroundStyle(.white)
                .offset(y: appeared ? 0 : 14).opacity(appeared ? 1 : 0)
            Text(prefs.t("tagline"))
                .font(.system(size: 13, design: .monospaced))
                .foregroundStyle(.white.opacity(0.5))
                .offset(y: appeared ? 0 : 14).opacity(appeared ? 1 : 0)

            VStack(spacing: 12) {
                TextField(prefs.t("user"), text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 16, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18).frame(height: 54)
                    .liquidGlass(.rounded(19), interactive: false)
                SecureField(prefs.t("pass"), text: $password)
                    .font(.system(size: 16, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18).frame(height: 54)
                    .liquidGlass(.rounded(19), interactive: false)
            }
            .padding(.top, 12)
            .offset(y: appeared ? 0 : 18).opacity(appeared ? 1 : 0)

            Button {
                Task { await store.auth(username: username, password: password, register: register) }
            } label: {
                Text(store.busy ? "[ ... ]" : (register ? prefs.t("create") : prefs.t("enter")))
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
            }.buttonStyle(PressStyle(enabled: prefs.animations)).disabled(store.busy)

            Button {
                withAnimation(prefs.anim) { register.toggle() }
                prefs.buzz()
            } label: {
                Text(register ? prefs.t("haveAccount") : prefs.t("firstTime"))
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.horizontal, 16).frame(height: 40)
                    .liquidGlass(.capsule)
            }.buttonStyle(PressStyle(enabled: prefs.animations))

            if !store.status.isEmpty {
                Text(store.status)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(prefs.accent)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
            }

            Spacer()
            Button { store.continueAsGuest() } label: {
                Text(prefs.t("guest"))
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.45))
                    .padding(.horizontal, 14).frame(height: 36)
                    .liquidGlass(.capsule)
            }.buttonStyle(PressStyle(enabled: prefs.animations))
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 16)
        .animation(prefs.animations ? .snappy(duration: 0.55) : nil, value: appeared)
        .onAppear { appeared = true }
    }
}

// MARK: Home — relogio digital + saudacao + progresso + lembretes

struct HomeView: View {
    @ObservedObject var store: Store
    @ObservedObject var prefs: Prefs
    var goMake: () -> Void

    private var visibleRows: [Reminder] {
        store.reminders.filter {
            $0.id != store.next?.id && (prefs.showDone || !$0.done)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                greeting.padding(.top, 16)
                digitalClock
                progressBar
                if let next = store.next {
                    nextCard(next)
                    HStack(spacing: 12) {
                        glassButton(prefs.t("doneBtn"), tint: prefs.accent.opacity(0.85), dark: true) {
                            withAnimation(prefs.anim) { store.toggle(next) }
                        }
                        glassButton("[SNOOZE \(prefs.snoozeMin)]", tint: nil, dark: false) {
                            withAnimation(prefs.anim) { store.snooze(next) }
                        }
                        glassButton(prefs.t("liveStart"), tint: nil, dark: false) {
                            store.startLive()
                        }
                        .frame(width: 92)
                    }
                } else {
                    emptyCard
                }
                ForEach(Array(visibleRows.enumerated()), id: \.element.id) { idx, r in
                    row(r)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .animation(prefs.animations
                                   ? .snappy(duration: 0.4).delay(min(Double(idx) * 0.04, 0.3))
                                   : nil, value: visibleRows.count)
                }
                Color.clear.frame(height: 8)
            }
        }
    }

    private var greeting: some View {
        let hour = Calendar.current.component(.hour, from: Date())
        let key = hour < 5 ? "evening" : (hour < 12 ? "morning" : (hour < 18 ? "afternoon" : "evening"))
        let name = prefs.displayName.trimmingCharacters(in: .whitespaces)
        return VStack(spacing: 2) {
            Text(name.isEmpty ? "\(prefs.t(key)) *" : "\(prefs.t(key)), \(name) *")
                .font(.system(size: 15, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.85))
            if !prefs.bio.trimmingCharacters(in: .whitespaces).isEmpty {
                Text(prefs.bio)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(prefs.accent.opacity(0.9)).lineLimit(1)
            }
        }
    }

    private var progressBar: some View {
        let total = max(store.reminders.count, 1)
        let frac = Double(store.doneCount) / Double(total)
        return VStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.10))
                    Capsule().fill(prefs.accent)
                        .frame(width: max(geo.size.width * frac, store.doneCount > 0 ? 14 : 0))
                }
            }
            .frame(height: 8)
            .animation(prefs.anim, value: frac)
            Text(store.pendingCount == 0 && store.doneCount > 0
                 ? prefs.t("allDone")
                 : "\(store.doneCount)/\(store.reminders.count) \(prefs.t("taskDone")) · \(store.pendingCount) \(prefs.t("remaining"))")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.white.opacity(0.5))
        }
        .padding(.horizontal, 4)
    }

    private var digitalClock: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let c = Calendar.current.dateComponents([.hour, .minute, .second, .weekday, .day, .month], from: context.date)
            let h24 = c.hour ?? 0
            let hShown = prefs.hour24 ? h24 : ((h24 + 11) % 12) + 1
            VStack(spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(String(format: "%02d:%02d", hShown, c.minute ?? 0))
                        .font(.system(size: 68, weight: .light, design: .rounded))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                    if prefs.showSeconds {
                        Text(String(format: "%02d", c.second ?? 0))
                            .font(.system(size: 26, weight: .light, design: .monospaced))
                            .foregroundStyle(prefs.accent)
                            .contentTransition(.numericText())
                    }
                    if !prefs.hour24 {
                        Text(h24 < 12 ? "AM" : "PM")
                            .font(.system(size: 15, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }
                .animation(prefs.animations ? .snappy(duration: 0.3) : nil, value: c.second)
                Text(dayLabel(weekday: c.weekday ?? 1, day: c.day ?? 1, month: c.month ?? 1))
                    .font(.system(size: 12, design: .monospaced))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
    }

    private func dayLabel(weekday: Int, day: Int, month: Int) -> String {
        let names = L.weekdays(prefs.lang)
        return "\(names[min(max(weekday, 1), 7)]) · \(day)/\(month)"
    }

    private func nextCard(_ r: Reminder) -> some View {
        HStack(spacing: 14) {
            Image(systemName: r.icon)
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .liquidGlass(.rounded(19), tint: palette[r.color % palette.count].opacity(0.4))
            VStack(alignment: .leading, spacing: 3) {
                Text(prefs.t("next")).font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.6).foregroundStyle(prefs.accent)
                Text(r.title).font(.system(size: 17, weight: .medium)).foregroundStyle(.white)
                Text(r.note.isEmpty ? timeLabel(r.date) : "\(timeLabel(r.date)) · \(r.note)")
                    .font(.system(size: 13)).foregroundStyle(.white.opacity(0.55)).lineLimit(1)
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
                Text(prefs.t("nothing")).font(.system(size: 17, weight: .medium)).foregroundStyle(.white)
                Text(prefs.t("createFirst")).font(.system(size: 12, design: .monospaced)).foregroundStyle(prefs.accent)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 26)
            .liquidGlass(.rounded(26))
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }

    private func row(_ r: Reminder) -> some View {
        HStack(spacing: 12) {
            Button { withAnimation(prefs.anim) { store.toggle(r) } } label: {
                Image(systemName: r.done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .light))
                    .foregroundStyle(r.done ? prefs.accent : .white.opacity(0.6))
                    .symbolEffect(.bounce, value: r.done)
                    .frame(width: 40, height: 40)
                    .liquidGlass(.circle, tint: r.done ? prefs.accent.opacity(0.35) : nil)
            }.buttonStyle(PressStyle(enabled: prefs.animations))
            RoundedRectangle(cornerRadius: 2)
                .fill(palette[r.color % palette.count]).frame(width: 3, height: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(r.title).font(.system(size: 16))
                    .foregroundStyle(.white.opacity(r.done ? 0.4 : 0.92))
                    .strikethrough(r.done, color: prefs.accent)
                Text(r.note.isEmpty ? timeLabel(r.date) : "\(timeLabel(r.date)) · \(r.note)")
                    .font(.system(size: 12)).foregroundStyle(.white.opacity(0.45)).lineLimit(1)
            }
            Spacer()
            Image(systemName: r.icon)
                .font(.system(size: 13, weight: .light))
                .foregroundStyle(.white.opacity(0.4))
            Text(shortTime(r.date)).font(.system(size: 15, design: .monospaced))
                .foregroundStyle(.white.opacity(0.55))
            Button { withAnimation(prefs.anim) { store.delete(r) } } label: {
                Text("[x]").font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(width: 38, height: 38)
                    .liquidGlass(.circle)
            }.buttonStyle(PressStyle(enabled: prefs.animations))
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
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }

    private func shortTime(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        let h24 = c.hour ?? 0
        let h = prefs.hour24 ? h24 : ((h24 + 11) % 12) + 1
        return String(format: "%02d:%02d", h, c.minute ?? 0)
    }
    private func timeLabel(_ d: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(d) { return prefs.t("today") }
        if cal.isDateInTomorrow(d) { return prefs.t("tomorrow") }
        if cal.isDateInYesterday(d) { return prefs.t("yesterday") }
        let c = cal.dateComponents([.day, .month], from: d)
        return "\(c.day ?? 1)/\(c.month ?? 1)"
    }
}

// MARK: Make — criar lembrete (favorito do Pan — mantido, + nota/icone/rapido)

struct MakeView: View {
    @ObservedObject var store: Store
    @ObservedObject var prefs: Prefs
    var done: () -> Void
    @State private var title = ""
    @State private var note = ""
    @State private var date = Date().addingTimeInterval(3600)
    @State private var color = 0
    @State private var icon = "cube"

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Text("[MAKE]").font(.system(size: 22, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white).padding(.top, 18)
                TextField(prefs.t("what"), text: $title)
                    .font(.system(size: 17)).foregroundStyle(.white)
                    .padding(.horizontal, 18).frame(height: 56)
                    .liquidGlass(.rounded(19), interactive: false)
                TextField(prefs.t("note"), text: $note)
                    .font(.system(size: 15)).foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 18).frame(height: 48)
                    .liquidGlass(.rounded(19), interactive: false)

                HStack(spacing: 8) {
                    quickChip(prefs.t("in5")) { date = Date().addingTimeInterval(300) }
                    quickChip(prefs.t("in1h")) { date = Date().addingTimeInterval(3600) }
                    quickChip(prefs.t("tomorrow9")) {
                        let cal = Calendar.current
                        let tomorrow = cal.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                        date = cal.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow) ?? tomorrow
                    }
                }

                DatePicker(prefs.t("when"), selection: $date, in: Date()...)
                    .datePickerStyle(.compact)
                    .colorScheme(.dark)
                    .tint(prefs.accent)
                    .padding(12)
                    .liquidGlass(.rounded(22), interactive: false)

                sectionLabel(prefs.t("icon"))
                HStack(spacing: 8) {
                    ForEach(reminderIcons, id: \.self) { name in
                        Button {
                            withAnimation(prefs.anim) { icon = name }
                            prefs.buzz()
                        } label: {
                            Image(systemName: name)
                                .font(.system(size: 17, weight: .light))
                                .foregroundStyle(icon == name ? .black : .white.opacity(0.75))
                                .frame(width: 40, height: 40)
                                .liquidGlass(.circle, tint: icon == name ? prefs.accent.opacity(0.9) : nil)
                        }.buttonStyle(PressStyle(enabled: prefs.animations))
                    }
                }

                sectionLabel(prefs.t("color"))
                HStack(spacing: 10) {
                    ForEach(palette.indices, id: \.self) { i in
                        Button {
                            withAnimation(prefs.anim) { color = i }
                            prefs.buzz()
                        } label: {
                            Circle().fill(palette[i]).frame(width: 30, height: 30)
                                .overlay(Circle().strokeBorder(.white, lineWidth: color == i ? 2 : 0))
                                .scaleEffect(color == i && prefs.animations ? 1.12 : 1)
                                .frame(width: 40, height: 40)
                                .liquidGlass(.circle, tint: color == i ? palette[i].opacity(0.45) : nil)
                        }.buttonStyle(PressStyle(enabled: prefs.animations))
                    }
                }

                Button {
                    let name = title.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else { return }
                    store.requestNotifications()
                    store.add(Reminder(title: name,
                                       note: note.trimmingCharacters(in: .whitespaces),
                                       date: date, color: color, icon: icon))
                    title = ""; note = ""
                    done()
                } label: {
                    Text(prefs.t("save"))
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity).frame(height: 54)
                        .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
                }.buttonStyle(PressStyle(enabled: prefs.animations))
                .opacity(title.trimmingCharacters(in: .whitespaces).isEmpty ? 0.45 : 1)
                .animation(prefs.anim, value: title.isEmpty)

                Text(store.loggedIn ? prefs.t("saveCloud") : prefs.t("saveLocal"))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.45))
            }
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .semibold, design: .monospaced))
            .tracking(1.6).foregroundStyle(prefs.accent)
    }

    private func quickChip(_ label: String, action: @escaping () -> Void) -> some View {
        Button { withAnimation(prefs.anim) { action() }; prefs.buzz() } label: {
            Text(label)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.horizontal, 14).frame(height: 38)
                .liquidGlass(.capsule)
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }
}

// MARK: Settings — perfil + idiomas + configs

struct SettingsView: View {
    @ObservedObject var store: Store
    @ObservedObject var prefs: Prefs

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text("[STNGS]").font(.system(size: 22, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white).padding(.top, 18)

                profileCard
                languageCard
                notifCard
                appearanceCard
                behaviorCard
                accountCard

                if !store.status.isEmpty {
                    Text(store.status).font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(prefs.accent)
                }

                Text("[LBR] LEMBRE · 3.1\nfeito pra lembrar.")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.35))
                    .padding(.top, 10)
                Color.clear.frame(height: 8)
            }
        }
    }

    // Perfil personalizavel
    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(prefs.t("profile"))
            HStack(spacing: 14) {
                Image(systemName: prefs.avatar)
                    .font(.system(size: 34, weight: .light))
                    .foregroundStyle(prefs.accent)
                    .frame(width: 72, height: 72)
                    .liquidGlass(.circle, tint: prefs.accent.opacity(0.3))
                VStack(alignment: .leading, spacing: 2) {
                    Text(prefs.displayName.isEmpty
                         ? (store.username.map { "@\($0)" } ?? prefs.t("noAccount"))
                         : prefs.displayName)
                        .font(.system(size: 18, weight: .semibold)).foregroundStyle(.white)
                    Text(store.username.map { "@\($0)" } ?? prefs.t("noAccount"))
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.5))
                    if !prefs.bio.isEmpty {
                        Text(prefs.bio).font(.system(size: 12))
                            .foregroundStyle(prefs.accent.opacity(0.9)).lineLimit(1)
                    }
                }
                Spacer()
            }
            TextField(prefs.t("displayName"), text: $prefs.displayName)
                .font(.system(size: 15)).foregroundStyle(.white)
                .padding(.horizontal, 16).frame(height: 48)
                .liquidGlass(.rounded(17), interactive: false)
            TextField(prefs.t("bio"), text: $prefs.bio)
                .font(.system(size: 14)).foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 16).frame(height: 44)
                .liquidGlass(.rounded(17), interactive: false)

            Text(prefs.t("avatar").uppercased())
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(1.4).foregroundStyle(.white.opacity(0.5))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                ForEach(avatarSymbols, id: \.self) { name in
                    Button {
                        withAnimation(prefs.anim) { prefs.avatar = name }
                        prefs.buzz()
                    } label: {
                        Image(systemName: name)
                            .font(.system(size: 18, weight: .light))
                            .foregroundStyle(prefs.avatar == name ? .black : .white.opacity(0.75))
                            .frame(maxWidth: .infinity).frame(height: 44)
                            .liquidGlass(.circle, tint: prefs.avatar == name ? prefs.accent.opacity(0.9) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }

            Text(prefs.t("accent").uppercased())
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(1.4).foregroundStyle(.white.opacity(0.5))
            HStack(spacing: 10) {
                ForEach(palette.indices, id: \.self) { i in
                    Button {
                        withAnimation(prefs.anim) { prefs.accentIdx = i }
                        prefs.buzz()
                    } label: {
                        Circle().fill(palette[i]).frame(width: 28, height: 28)
                            .overlay(Circle().strokeBorder(.white, lineWidth: prefs.accentIdx == i ? 2 : 0))
                            .scaleEffect(prefs.accentIdx == i && prefs.animations ? 1.15 : 1)
                            .frame(width: 38, height: 38)
                            .liquidGlass(.circle, tint: prefs.accentIdx == i ? palette[i].opacity(0.45) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
            Text(prefs.t("profileLocal"))
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.white.opacity(0.35))
        }
        .card(prefs)
    }

    private var languageCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(prefs.t("language"))
            HStack(spacing: 8) {
                ForEach(Lang.allCases, id: \.self) { lang in
                    Button {
                        withAnimation(prefs.anim) { prefs.lang = lang }
                        prefs.buzz()
                    } label: {
                        Text(lang.label)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(prefs.lang == lang ? .black : .white.opacity(0.65))
                            .frame(maxWidth: .infinity).frame(height: 44)
                            .liquidGlass(.capsule, tint: prefs.lang == lang ? prefs.accent.opacity(0.9) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
            Text(prefs.lang.flagName)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.white.opacity(0.45))
        }
        .card(prefs)
    }

    private var notifCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(prefs.t("notifs"))
            toggleRow(prefs.t("notifyDone"), isOn: $prefs.notifyDone)
            toggleRow(prefs.t("sound"), isOn: $prefs.soundOn) { store.reschedule() }
            toggleRow(prefs.t("badge"), isOn: $prefs.badgeOn) { store.reschedule() }
            settingButton(prefs.t("allowNotif"), tint: nil, dark: false) {
                store.requestNotifications()
                prefs.buzz()
            }
        }
        .card(prefs)
    }

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(prefs.t("appearance"))
            toggleRow(prefs.t("animations"), isOn: $prefs.animations)
            toggleRow(prefs.t("haptics"), isOn: $prefs.haptics)
            toggleRow(prefs.t("showSeconds"), isOn: $prefs.showSeconds)
            toggleRow(prefs.t("hour24"), isOn: $prefs.hour24)
            HStack {
                Text(prefs.t("dust")).font(.system(size: 14)).foregroundStyle(.white.opacity(0.9))
                Spacer()
                ForEach(Array([prefs.t("off"), prefs.t("low"), prefs.t("high")].enumerated()), id: \.offset) { i, label in
                    Button {
                        withAnimation(prefs.anim) { prefs.dust = i }
                        prefs.buzz()
                    } label: {
                        Text(label)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(prefs.dust == i ? .black : .white.opacity(0.65))
                            .padding(.horizontal, 12).frame(height: 34)
                            .liquidGlass(.capsule, tint: prefs.dust == i ? prefs.accent.opacity(0.9) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
            .padding(.horizontal, 14).frame(height: 52)
            .liquidGlass(.rounded(17), interactive: false)
        }
        .card(prefs)
    }

    private var behaviorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(prefs.t("behavior"))
            HStack {
                Text(prefs.t("snoozeMin")).font(.system(size: 14)).foregroundStyle(.white.opacity(0.9))
                Spacer()
                ForEach([5, 9, 15, 30], id: \.self) { mins in
                    Button {
                        withAnimation(prefs.anim) { prefs.snoozeMin = mins }
                        prefs.buzz()
                        store.setupNotifications()
                    } label: {
                        Text("\(mins)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(prefs.snoozeMin == mins ? .black : .white.opacity(0.65))
                            .frame(width: 42, height: 34)
                            .liquidGlass(.capsule, tint: prefs.snoozeMin == mins ? prefs.accent.opacity(0.9) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
            .padding(.horizontal, 14).frame(height: 52)
            .liquidGlass(.rounded(17), interactive: false)
            toggleRow(prefs.t("showDone"), isOn: $prefs.showDone)
            toggleRow(prefs.t("liveAuto"), isOn: $prefs.liveAuto)
            settingButton("[ LIVE ACTIVITY ]", tint: nil, dark: false) { store.startLive() }
        }
        .card(prefs)
    }

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(prefs.t("account"))
            Text(store.username.map { "@\($0)" } ?? prefs.t("noAccount"))
                .font(.system(size: 17, weight: .medium)).foregroundStyle(.white)
            Text(store.loggedIn ? prefs.t("cloudData") : prefs.t("localData"))
                .font(.system(size: 12)).foregroundStyle(.white.opacity(0.5))
            if store.loggedIn {
                settingButton(prefs.t("syncNow"), tint: prefs.accent.opacity(0.85), dark: true) {
                    Task { await store.syncNow() }
                }
                settingButton(prefs.t("logout"), tint: nil, dark: false) { store.logout() }
            } else {
                settingButton(prefs.t("loginBtn"), tint: prefs.accent.opacity(0.85), dark: true) {
                    store.guest = false
                    UserDefaults.standard.set(false, forKey: "lembre.guest")
                }
            }
        }
        .card(prefs)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text).font(.system(size: 10, weight: .semibold, design: .monospaced))
            .tracking(1.6).foregroundStyle(prefs.accent)
    }

    private func toggleRow(_ label: String, isOn: Binding<Bool>,
                           onChange: @escaping () -> Void = {}) -> some View {
        Button {
            withAnimation(prefs.anim) { isOn.wrappedValue.toggle() }
            prefs.buzz()
            onChange()
        } label: {
            HStack {
                Text(label).font(.system(size: 14)).foregroundStyle(.white.opacity(0.9))
                Spacer()
                Text(isOn.wrappedValue ? "[x]" : "[ ]")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(isOn.wrappedValue ? .black : .white.opacity(0.55))
                    .frame(width: 52, height: 34)
                    .liquidGlass(.capsule, tint: isOn.wrappedValue ? prefs.accent.opacity(0.9) : nil)
            }
            .padding(.horizontal, 14).frame(height: 52)
            .liquidGlass(.rounded(17), interactive: false)
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }

    private func settingButton(_ label: String, tint: Color?, dark: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(dark ? .black : .white)
                .frame(maxWidth: .infinity).frame(height: 52)
                .liquidGlass(.capsule, tint: tint)
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }
}

extension View {
    func card(_ prefs: Prefs) -> some View {
        self.frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .liquidGlass(.rounded(22), interactive: false)
    }
}

#Preview { ContentView() }

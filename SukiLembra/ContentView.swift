import SwiftUI
import Combine
import UserNotifications
import ActivityKit
import PhotosUI
import Security
#if canImport(UIKit)
import UIKit
#endif

// MARK: - [ Lembre ] 3.4 — consolidacao: Keychain, recorrencia,
// snooze inteligente, orbita meia-noite/atrasados, sync por ID com
// tombstones + retry, guest local persistente separado da conta.
// 3.3 — blur gradual nas bordas do scroll,
// conta 100% servidor (logout limpa local), assinatura orbita do dia.
// 3.2 — responsivo (safe area/Dynamic Type), conta
// por email com codigo, foto de perfil, deletar conta, Sync simples.
// mais configs, animacoes leves, Live Activity. Login + MAKE (favoritos
// do Pan) mantidos; tudo botao Liquid Glass oficial.
// Performance: relogio 1x/s (so texto), fundo ASCII estatico 1x,
// animacoes so transform/opacity, sync so quando muda. Nada por frame.
// Backend: lembre-api.pages.dev (Sync).

private let apiBase = "https://lembre-api.lembre-pan.workers.dev"

// DIGITAL INSTRUMENT — Quiet Power (direcao 3.4)
private let lembreBG = Color(red: 0.031, green: 0.039, blue: 0.035)      // #080A09
private let lembreCard = Color(red: 0.082, green: 0.098, blue: 0.082)    // #151915
private let lembreBorder = Color(red: 0.145, green: 0.165, blue: 0.149)  // #252A26
private let lembreText = Color(red: 0.945, green: 0.949, blue: 0.925)    // #F1F2EC
private let lembreMuted = Color(red: 0.522, green: 0.545, blue: 0.518)   // #858B84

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
        "tagline": ["pt": "teus lembretes, sempre contigo", "en": "your reminders, always with you", "de": "deine Erinnerungen, immer dabei", "it": "i tuoi promemoria, sempre con te", "es": "tus recordatorios, siempre contigo"],
        "user": ["pt": "email", "en": "email", "de": "E-Mail", "it": "email", "es": "email"],
        "emailOrUser": ["pt": "email (ou usuario antigo)", "en": "email (or old username)", "de": "E-Mail (oder alter Name)", "it": "email (o vecchio nome)", "es": "email (o usuario antiguo)"],
        "code": ["pt": "codigo de 6 digitos do email", "en": "6-digit code from email", "de": "6-stelliger Code aus der E-Mail", "it": "codice di 6 cifre via email", "es": "codigo de 6 digitos del email"],
        "sendCode": ["pt": "[ ENVIAR CODIGO ]", "en": "[ SEND CODE ]", "de": "[ CODE SENDEN ]", "it": "[ INVIA CODICE ]", "es": "[ ENVIAR CODIGO ]"],
        "verify": ["pt": "[ VERIFICAR E CRIAR ]", "en": "[ VERIFY + CREATE ]", "de": "[ PRUEFEN + ERSTELLEN ]", "it": "[ VERIFICA + CREA ]", "es": "[ VERIFICAR + CREAR ]"],
        "codeSent": ["pt": "codigo enviado, confere teu email", "en": "code sent, check your email", "de": "Code gesendet, pruefe deine E-Mail", "it": "codice inviato, controlla email", "es": "codigo enviado, revisa tu email"],
        "resend": ["pt": "reenviar codigo", "en": "resend code", "de": "Code erneut senden", "it": "reinvia codice", "es": "reenviar codigo"],
        "systemLang": ["pt": "sistema", "en": "system", "de": "System", "it": "sistema", "es": "sistema"],
        "notifyDue": ["pt": "avisar na hora da tarefa", "en": "notify at task time", "de": "zur Aufgabe melden", "it": "avvisa all'ora", "es": "avisar a la hora"],
        "photo": ["pt": "[ FOTO DE PERFIL ]", "en": "[ PROFILE PHOTO ]", "de": "[ PROFILFOTO ]", "it": "[ FOTO PROFILO ]", "es": "[ FOTO DE PERFIL ]"],
        "removePhoto": ["pt": "tirar foto", "en": "remove photo", "de": "Foto entfernen", "it": "rimuovi foto", "es": "quitar foto"],
        "deleteAccount": ["pt": "[ DELETAR CONTA ]", "en": "[ DELETE ACCOUNT ]", "de": "[ KONTO LOESCHEN ]", "it": "[ ELIMINA ACCOUNT ]", "es": "[ ELIMINAR CUENTA ]"],
        "deleteWarn": ["pt": "apaga conta, lembretes e perfil pra sempre. confirma com tua senha:", "en": "deletes account, reminders and profile forever. confirm with password:", "de": "loescht Konto, Erinnerungen und Profil fuer immer. Passwort bestaetigen:", "it": "elimina account, promemoria e profilo per sempre. conferma password:", "es": "elimina cuenta, recordatorios y perfil para siempre. confirma contrasena:"],
        "cancel": ["pt": "[ CANCELAR ]", "en": "[ CANCEL ]", "de": "[ ABBRECHEN ]", "it": "[ ANNULLA ]", "es": "[ CANCELAR ]"],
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
        "saveCloud": ["pt": "Sync", "en": "Sync", "de": "Sync", "it": "Sync", "es": "Sync"],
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
        "syncNow": ["pt": "[ SYNC ]", "en": "[ SYNC ]", "de": "[ SYNC ]", "it": "[ SYNC ]", "es": "[ SYNC ]"],
        "logout": ["pt": "[ SAIR DA CONTA ]", "en": "[ LOG OUT ]", "de": "[ ABMELDEN ]", "it": "[ ESCI ]", "es": "[ SALIR ]"],
        "loginBtn": ["pt": "[ ENTRAR / CRIAR CONTA ]", "en": "[ LOG IN / CREATE ACCOUNT ]", "de": "[ ANMELDEN / KONTO ]", "it": "[ ACCEDI / CREA ACCOUNT ]", "es": "[ ENTRAR / CREAR CUENTA ]"],
        "noAccount": ["pt": "sem conta (local)", "en": "no account (local)", "de": "kein Konto (lokal)", "it": "nessun account (locale)", "es": "sin cuenta (local)"],
        "cloudData": ["pt": "Sync", "en": "Sync", "de": "Sync", "it": "Sync", "es": "Sync"],
        "localData": ["pt": "dados so neste aparelho", "en": "data only on this device", "de": "Daten nur auf diesem Geraet", "it": "dati solo su questo dispositivo", "es": "datos solo en este dispositivo"],
        "profileLocal": ["pt": "Sync", "en": "Sync", "de": "Sync", "it": "Sync", "es": "Sync"],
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
        "repeat": ["pt": "REPETIR", "en": "REPEAT", "de": "WIEDERHOLEN", "it": "RIPETI", "es": "REPETIR"],
        "once": ["pt": "uma vez", "en": "once", "de": "einmal", "it": "una volta", "es": "una vez"],
        "daily": ["pt": "todo dia", "en": "every day", "de": "jeden Tag", "it": "ogni giorno", "es": "cada dia"],
        "weekly": ["pt": "semanal", "en": "weekly", "de": "woechentlich", "it": "settimanale", "es": "semanal"],
        "overdue": ["pt": "atrasado", "en": "overdue", "de": "ueberfaellig", "it": "in ritardo", "es": "atrasado"],
        "now": ["pt": "agora", "en": "now", "de": "jetzt", "it": "ora", "es": "ahora"],
        "afterLunch": ["pt": "depois do almoco", "en": "after lunch", "de": "nach dem Mittag", "it": "dopo pranzo", "es": "despues de comer"],
        "tomorrowMorning": ["pt": "amanha de manha", "en": "tomorrow morning", "de": "morgen frueh", "it": "domani mattina", "es": "manana por la manana"],
        "nextTime": ["pt": "proxima", "en": "next", "de": "naechste", "it": "prossima", "es": "proxima"],
        "allClear": ["pt": "[ ALL CLEAR ]", "en": "[ ALL CLEAR ]", "de": "[ ALLES KLAR ]", "it": "[ TUTTO LIBERO ]", "es": "[ TODO LIBRE ]"],
        "dayYours": ["pt": "o dia e teu.", "en": "your day is yours.", "de": "der Tag gehoert dir.", "it": "la giornata e tua.", "es": "el dia es tuyo."],
        "preferences": ["pt": "PREFERENCIAS", "en": "PREFERENCES", "de": "EINSTELLUNGEN", "it": "PREFERENZE", "es": "PREFERENCIAS"],
        "guestSaved": ["pt": "salvo neste iPhone (sem conta)", "en": "saved on this iPhone (no account)", "de": "auf diesem iPhone gespeichert", "it": "salvato su questo iPhone", "es": "guardado en este iPhone"],
    ]
}

// MARK: Preferencias + perfil (locais, UserDefaults)

@MainActor
final class Prefs: ObservableObject {
    private let ud = UserDefaults.standard
    @Published var lang: Lang { didSet { ud.set(lang.rawValue, forKey: "lembre.lang") } }
    @Published var followSystemLang: Bool { didSet { ud.set(followSystemLang, forKey: "lembre.followSystemLang") } }
    // Conta/perfil/configs: SO servidor. Nada disso grava local (3.3);
    // didSet so avisa pra sincronizar quando logado.
    var onAccountChange: (() -> Void)?
    var applyingRemote = false
    private func changed() { if !applyingRemote { onAccountChange?() } }
    @Published var photoData: Data? { didSet { changed() } }
    @Published var notifyDue: Bool { didSet { changed() } }
    @Published var displayName: String { didSet { changed() } }
    @Published var bio: String { didSet { changed() } }
    @Published var avatar: String { didSet { changed() } }
    @Published var accentIdx: Int { didSet { changed() } }
    @Published var haptics: Bool { didSet { changed() } }
    @Published var animations: Bool { didSet { changed() } }
    @Published var showSeconds: Bool { didSet { changed() } }
    @Published var hour24: Bool { didSet { changed() } }
    @Published var snoozeMin: Int { didSet { changed() } }
    @Published var notifyDone: Bool { didSet { changed() } }
    @Published var soundOn: Bool { didSet { changed() } }
    @Published var badgeOn: Bool { didSet { changed() } }
    @Published var showDone: Bool { didSet { changed() } }
    @Published var dust: Int { didSet { changed() } }
    @Published var liveAuto: Bool { didSet { changed() } }

    init() {
        let d = UserDefaults.standard
        // Padrao: seguir o idioma do sistema (migracao 3.2 liga uma vez).
        followSystemLang = d.object(forKey: "lembre.followSystemLang") as? Bool ?? true
        lang = Lang(rawValue: d.string(forKey: "lembre.lang") ?? "") ?? Prefs.systemLang
        // Defaults limpos: perfil/configs vem do servidor ao logar.
        photoData = nil; notifyDue = true; displayName = ""; bio = ""
        avatar = "person.crop.circle"; accentIdx = 0; haptics = true
        animations = true; showSeconds = true; hour24 = true; snoozeMin = 9
        notifyDone = true; soundOn = true; badgeOn = true; showDone = true
        dust = 1; liveAuto = false
        Prefs.wipeLegacyLocal()
    }

    static func wipeLegacyLocal() {
        for k in ["lembre.photoData","lembre.displayName","lembre.bio","lembre.avatar",
                  "lembre.accentIdx","lembre.haptics","lembre.animations","lembre.showSeconds",
                  "lembre.hour24","lembre.snoozeMin","lembre.notifyDone","lembre.soundOn",
                  "lembre.badgeOn","lembre.showDone","lembre.dust","lembre.liveAuto","lembre.notifyDue"] {
            UserDefaults.standard.removeObject(forKey: k)
        }
    }
    /// Logout/troca de conta: volta tudo ao padrao, sem rastro da conta.
    func resetAccount() {
        applyingRemote = true
        photoData = nil; displayName = ""; bio = ""; avatar = "person.crop.circle"
        accentIdx = 0; notifyDue = true; haptics = true; animations = true
        showSeconds = true; hour24 = true; snoozeMin = 9; notifyDone = true
        soundOn = true; badgeOn = true; showDone = true; dust = 1; liveAuto = false
        applyingRemote = false
        Prefs.wipeLegacyLocal()
    }
    static var systemLang: Lang {
        for pref in Locale.preferredLanguages {
            let code = String(pref.prefix(2)).lowercased()
            if let l = Lang(rawValue: code) { return l }
        }
        return .en
    }
    var effectiveLang: Lang { followSystemLang ? Prefs.systemLang : lang }
    var accent: Color { palette[((accentIdx % palette.count) + palette.count) % palette.count] }
    var anim: Animation? { animations ? .snappy(duration: 0.24) : nil }
    func t(_ key: String) -> String { L.t(key, effectiveLang) }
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

// MARK: Dynamic Type — fonte que escala com o sistema (teto 1.6x)
extension Font {
    static func scaled(_ size: CGFloat, weight: Font.Weight = .regular,
                       design: Font.Design = .default) -> Font {
        #if canImport(UIKit)
        let grown = UIFontMetrics.default.scaledValue(for: size)
        return .system(size: min(grown, size * 1.6), weight: weight, design: design)
        #else
        return .system(size: size, weight: weight, design: design)
        #endif
    }
}

// MARK: Liquid Glass oficial

enum GlassShape { case capsule, rounded(CGFloat), circle }

extension View {
    /// Superficie padrao Quiet Power: grafite solido + borda fina.
    /// Menos capsulas de vidro; glass de verdade so homebar/flutuantes.
    func liquidGlass(_ shape: GlassShape, tint: Color? = nil, interactive: Bool = true) -> some View {
        self.background(lembreCard, in: anyShape(shape))
            .background((tint ?? .clear).opacity(tint == nil ? 0 : 0.55), in: anyShape(shape))
            .overlay(anyShape(shape).stroke(lembreBorder, lineWidth: 1))
    }
    @ViewBuilder
    func trueGlass(_ shape: GlassShape, tint: Color? = nil, interactive: Bool = true) -> some View {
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
    // 3.4: recorrencia + tombstone de exclusao (sync por ID)
    var repeatRule: String = "none" // none | daily | weekly
    var weekdays: [Int] = []        // 1=dom ... 7=sab (weekly)
    var deleted: Bool = false

    init(id: String = UUID().uuidString, title: String, note: String = "",
         date: Date, done: Bool = false, color: Int = 0,
         icon: String = "cube", updatedAt: Date = Date(),
         repeatRule: String = "none", weekdays: [Int] = [], deleted: Bool = false) {
        self.id = id; self.title = title; self.note = note; self.date = date
        self.done = done; self.color = color; self.icon = icon; self.updatedAt = updatedAt
        self.repeatRule = repeatRule; self.weekdays = weekdays; self.deleted = deleted
    }

    var isRecurring: Bool { repeatRule == "daily" || repeatRule == "weekly" }

    /// Proxima ocorrencia depois de `from`, mantendo o horario local
    /// (Calendar trata virada de dia/mes e horario de verao).
    func nextOccurrence(after from: Date, calendar cal: Calendar = .current) -> Date? {
        switch repeatRule {
        case "daily":
            var d = date
            while d <= from {
                guard let n = cal.date(byAdding: .day, value: 1, to: d) else { return nil }
                d = n
            }
            return d
        case "weekly":
            let days = weekdays.isEmpty ? [cal.component(.weekday, from: date)] : weekdays
            var d = date
            for _ in 0..<370 {
                if d > from && days.contains(cal.component(.weekday, from: d)) { return d }
                guard let n = cal.date(byAdding: .day, value: 1, to: d) else { return nil }
                d = n
            }
            return nil
        default:
            return nil
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, note, date, done, color, icon, updatedAt
        case repeatRule, weekdays, deleted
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
        repeatRule = try c.decodeIfPresent(String.self, forKey: .repeatRule) ?? "none"
        weekdays = try c.decodeIfPresent([Int].self, forKey: .weekdays) ?? []
        deleted = try c.decodeIfPresent(Bool.self, forKey: .deleted) ?? false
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

// MARK: Keychain — token de sessao fora do UserDefaults (3.4)

enum KeychainStore {
    private static let service = "com.kyoto.sukilembra"
    private static let account = "session-token"
    static func save(_ value: String) {
        delete()
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: Data(value.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        SecItemAdd(query as CFDictionary, nil)
    }
    static func load() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    static func delete() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: Store (local + Sync)

@MainActor
final class Store: ObservableObject {
    @Published var reminders: [Reminder] = []
    @Published var username: String? = UserDefaults.standard.string(forKey: "lembre.username")
    @Published var guest: Bool = UserDefaults.standard.bool(forKey: "lembre.guest")
    @Published var status: String = ""
    @Published var awaitingCode = false
    @Published var busy = false
    @Published var toast: String? = nil
    @Published var celebrate = 0

    weak var prefs: Prefs?
    private var toastTask: Task<Void, Never>?

    private var cachedToken: String? = nil
    private var tokenLoaded = false
    private var token: String? {
        get {
            if !tokenLoaded {
                tokenLoaded = true
                cachedToken = KeychainStore.load()
                if cachedToken == nil,
                   let legacy = UserDefaults.standard.string(forKey: "lembre.token") {
                    // migracao 3.4: UserDefaults -> Keychain, apaga o antigo
                    cachedToken = legacy
                    KeychainStore.save(legacy)
                }
                UserDefaults.standard.removeObject(forKey: "lembre.token")
            }
            return cachedToken
        }
        set {
            tokenLoaded = true
            cachedToken = newValue
            if let newValue { KeychainStore.save(newValue) } else { KeychainStore.delete() }
            UserDefaults.standard.removeObject(forKey: "lembre.token")
        }
    }
    private var pushTask: Task<Void, Never>?

    private var docsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    private var fileURL: URL { docsURL.appendingPathComponent("lembre-reminders.json") }
    // 3.4: guest tem arquivo PROPRIO, separado da conta. Sobrevive a
    // fechar o app; login/logout nao tocam nele, conta nao vaza pra ele.
    private var guestURL: URL { docsURL.appendingPathComponent("lembre-guest.json") }
    private var guestProfileURL: URL { docsURL.appendingPathComponent("lembre-guest-profile.json") }

    init() {
        try? FileManager.default.removeItem(at: fileURL) // legado <=3.3
        reminders = []
        if guest && !loggedIn { loadGuest() }
    }

    private func loadGuest() {
        if let data = try? Data(contentsOf: guestURL),
           let list = try? JSONDecoder.lembre.decode([Reminder].self, from: data) {
            reminders = list.filter { !$0.deleted }
            sort()
        } else {
            reminders = []
        }
    }
    private func saveGuest() {
        let visible = reminders.filter { !$0.deleted }
        if let data = try? JSONEncoder.lembre.encode(visible) {
            try? data.write(to: guestURL, options: [.atomic])
        }
    }

    var loggedIn: Bool { username != nil && token != nil }
    var visible: [Reminder] { reminders.filter { !$0.deleted } }
    // Atrasado continua sendo o "proximo" (destaque), nao some depois de 1h.
    var next: Reminder? { visible.first { !$0.done } }
    var doneCount: Int { visible.filter { $0.done }.count }
    var pendingCount: Int { visible.filter { !$0.done }.count }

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
        if guest && !loggedIn { saveGuest() }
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
        if !reminders[i].done && reminders[i].isRecurring {
            // Recorrente feito = avanca pra proxima ocorrencia, nao encerra.
            let title = reminders[i].title
            if let nextDate = reminders[i].nextOccurrence(after: Date()) {
                reminders[i].date = nextDate
            }
            reminders[i].updatedAt = Date()
            persist()
            celebrate += 1
            prefs?.buzz(success: true)
            let c = Calendar.current.dateComponents([.day, .month, .hour, .minute], from: reminders[i].date)
            showToast("[ ✓ ] \(prefs?.t("taskDone") ?? "feito"): \(title) · \(prefs?.t("nextTime") ?? "proxima") \(c.day ?? 1)/\(c.month ?? 1) \(String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0))")
            if prefs?.notifyDone != false { notifyDoneNow(title: title) }
            updateLive()
            return
        }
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

    /// Snooze inteligente: ate uma data (depois do almoco, amanha 9h...).
    func snooze(_ r: Reminder, to date: Date, label: String) {
        guard let i = reminders.firstIndex(where: { $0.id == r.id }) else { return }
        reminders[i].date = date
        reminders[i].done = false; reminders[i].updatedAt = Date(); persist()
        prefs?.buzz()
        showToast("[ z ] \(label): \(reminders[i].title)")
        updateLive()
    }

    func delete(_ r: Reminder) {
        // Tombstone (3.4): marca deleted em vez de sumir, pra exclusao
        // sincronizar e nao ressuscitar de outro aparelho. Guest apaga de vez.
        if loggedIn {
            guard let i = reminders.firstIndex(where: { $0.id == r.id }) else { return }
            reminders[i].deleted = true; reminders[i].updatedAt = Date()
        } else {
            reminders.removeAll { $0.id == r.id }
        }
        persist()
        prefs?.buzz()
        showToast("[ x ] \(prefs?.t("deleted") ?? "apagado"): \(r.title)")
        updateLive()
    }

    // MARK: API

    private struct AuthResponse: Decodable { var ok: Bool?; var token: String?; var username: String?; var email: String?; var error: String?; var code: String? }
    private struct DataResponse: Decodable { var reminders: [Reminder]?; var updatedAt: Double?; var error: String? }
    private struct DataPayload: Encodable { var merge: Bool; var reminders: [Reminder] }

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

    private func finishAuth(token tok: String, name: String) async {
        token = tok; username = name; guest = false; awaitingCode = false
        UserDefaults.standard.set(name, forKey: "lembre.username")
        UserDefaults.standard.set(false, forKey: "lembre.guest")
        status = "Sync \u{2713}"
        prefs?.buzz(success: true)
        await pullProfile()
        await pull(mergeLocal: false)
        schedulePush()
    }

    /// Login: email (contas novas) ou usuario (contas antigas).
    func login(identifier raw: String, password: String) async {
        let id = raw.trimmingCharacters(in: .whitespaces).lowercased()
        guard id.count >= 3 else { status = "email invalido"; return }
        guard password.count >= 6 else { status = "senha: minimo 6 caracteres"; return }
        busy = true; status = "..."
        defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["email": id, "username": id, "password": password])
            let data = try await request("/login", method: "POST", body: body)
            let resp = try JSONDecoder().decode(AuthResponse.self, from: data)
            guard let tok = resp.token, let name = resp.username else {
                status = resp.error ?? "nao deu, tenta de novo"; return
            }
            await finishAuth(token: tok, name: name)
        } catch { status = "sem conexao, tenta de novo" }
    }

    /// Criar conta passo 1: email unico + senha -> codigo por email.
    func requestCode(email raw: String, password: String) async {
        let email = raw.trimmingCharacters(in: .whitespaces).lowercased()
        guard email.contains("@"), email.contains(".") else { status = "email invalido"; return }
        guard password.count >= 6 else { status = "senha: minimo 6 caracteres"; return }
        busy = true; status = "..."
        defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["email": email, "password": password])
            let data = try await request("/auth/request-code", method: "POST", body: body)
            let resp = try JSONDecoder().decode(AuthResponse.self, from: data)
            if resp.ok == true {
                awaitingCode = true
                status = prefs?.t("codeSent") ?? "codigo enviado"
                prefs?.buzz(success: true)
            } else {
                status = resp.error ?? "nao deu, tenta de novo"
            }
        } catch { status = "sem conexao, tenta de novo" }
    }

    /// Criar conta passo 2: codigo de 6 digitos -> conta criada.
    func verifyCode(email raw: String, code: String) async {
        let email = raw.trimmingCharacters(in: .whitespaces).lowercased()
        busy = true; status = "..."
        defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["email": email, "code": code.trimmingCharacters(in: .whitespaces)])
            let data = try await request("/auth/verify", method: "POST", body: body)
            let resp = try JSONDecoder().decode(AuthResponse.self, from: data)
            guard let tok = resp.token, let name = resp.username else {
                status = resp.error ?? "codigo errado"; return
            }
            await finishAuth(token: tok, name: name)
        } catch { status = "sem conexao, tenta de novo" }
    }

    /// Deletar conta pra sempre (servidor apaga conta+dados+perfil+sessoes).
    func deleteAccount(password: String) async -> Bool {
        guard loggedIn else { return false }
        busy = true; defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["password": password])
            let data = try await request("/account", method: "DELETE", body: body, auth: true)
            let resp = try JSONDecoder().decode(AuthResponse.self, from: data)
            guard resp.ok == true else { status = resp.error ?? "nao deu"; return false }
            wipeLocalAccount()
            return true
        } catch { status = "sem conexao, tenta de novo"; return false }
    }

    // Perfil sincronizado (nome/bio/avatar/cor/foto pequena)
    private struct SettingsPayload: Codable {
        var notifyDue: Bool?; var haptics: Bool?; var animations: Bool?
        var showSeconds: Bool?; var hour24: Bool?; var snoozeMin: Int?
        var notifyDone: Bool?; var soundOn: Bool?; var badgeOn: Bool?
        var showDone: Bool?; var dust: Int?; var liveAuto: Bool?
    }
    private struct ProfilePayload: Codable {
        var displayName: String?; var bio: String?; var avatar: String?
        var accentIdx: Int?; var photo: String?; var settings: SettingsPayload?
    }
    private var profileTask: Task<Void, Never>?
    func scheduleProfilePush() {
        guard loggedIn else { return }
        profileTask?.cancel()
        profileTask = Task {
            try? await Task.sleep(nanoseconds: 900_000_000)
            guard !Task.isCancelled else { return }
            pushProfile()
        }
    }
    func pushProfile() {
        guard loggedIn, let prefs else { return }
        Task {
            let payload = ProfilePayload(displayName: prefs.displayName, bio: prefs.bio,
                                         avatar: prefs.avatar, accentIdx: prefs.accentIdx,
                                         photo: prefs.photoData?.base64EncodedString(),
                                         settings: SettingsPayload(
                                            notifyDue: prefs.notifyDue, haptics: prefs.haptics,
                                            animations: prefs.animations, showSeconds: prefs.showSeconds,
                                            hour24: prefs.hour24, snoozeMin: prefs.snoozeMin,
                                            notifyDone: prefs.notifyDone, soundOn: prefs.soundOn,
                                            badgeOn: prefs.badgeOn, showDone: prefs.showDone,
                                            dust: prefs.dust, liveAuto: prefs.liveAuto))
            if let body = try? JSONEncoder().encode(payload) {
                _ = try? await request("/profile", method: "PUT", body: body, auth: true)
            }
        }
    }
    func pullProfile() async {
        guard loggedIn, prefs != nil else { return }
        guard let data = try? await request("/profile", method: "GET", auth: true),
              let prof = try? JSONDecoder().decode(ProfilePayload.self, from: data) else { return }
        applyProfile(prof) // servidor e a verdade (inclusive vazio/sem foto)
        reschedule()
    }

    func continueAsGuest() {
        // Guest persistente e separado: carrega arquivo proprio (3.4).
        prefs?.resetAccount()
        loadGuest()
        loadGuestProfile()
        guest = true
        UserDefaults.standard.set(true, forKey: "lembre.guest")
        status = ""
        persist(push: false)
    }

    /// Mudanca de perfil/configs: conta -> servidor; guest -> arquivo local.
    func accountPrefsChanged() {
        if loggedIn { scheduleProfilePush() }
        else if guest { saveGuestProfile() }
    }
    private func saveGuestProfile() {
        guard let prefs else { return }
        let payload = ProfilePayload(displayName: prefs.displayName, bio: prefs.bio,
                                     avatar: prefs.avatar, accentIdx: prefs.accentIdx,
                                     photo: prefs.photoData?.base64EncodedString(),
                                     settings: SettingsPayload(
                                        notifyDue: prefs.notifyDue, haptics: prefs.haptics,
                                        animations: prefs.animations, showSeconds: prefs.showSeconds,
                                        hour24: prefs.hour24, snoozeMin: prefs.snoozeMin,
                                        notifyDone: prefs.notifyDone, soundOn: prefs.soundOn,
                                        badgeOn: prefs.badgeOn, showDone: prefs.showDone,
                                        dust: prefs.dust, liveAuto: prefs.liveAuto))
        if let data = try? JSONEncoder().encode(payload) {
            try? data.write(to: guestProfileURL, options: [.atomic])
        }
    }
    private func loadGuestProfile() {
        guard let prefs,
              let data = try? Data(contentsOf: guestProfileURL),
              let prof = try? JSONDecoder().decode(ProfilePayload.self, from: data) else { return }
        applyProfile(prof)
    }
    private func applyProfile(_ prof: ProfilePayload) {
        guard let prefs else { return }
        prefs.applyingRemote = true
        prefs.displayName = prof.displayName ?? ""
        prefs.bio = prof.bio ?? ""
        prefs.avatar = (prof.avatar?.isEmpty == false) ? prof.avatar! : "person.crop.circle"
        prefs.accentIdx = prof.accentIdx ?? 0
        prefs.photoData = prof.photo.flatMap { Data(base64Encoded: $0) }
        if let st = prof.settings {
            if let v = st.notifyDue { prefs.notifyDue = v }
            if let v = st.haptics { prefs.haptics = v }
            if let v = st.animations { prefs.animations = v }
            if let v = st.showSeconds { prefs.showSeconds = v }
            if let v = st.hour24 { prefs.hour24 = v }
            if let v = st.snoozeMin { prefs.snoozeMin = v }
            if let v = st.notifyDone { prefs.notifyDone = v }
            if let v = st.soundOn { prefs.soundOn = v }
            if let v = st.badgeOn { prefs.badgeOn = v }
            if let v = st.showDone { prefs.showDone = v }
            if let v = st.dust { prefs.dust = v }
            if let v = st.liveAuto { prefs.liveAuto = v }
        }
        prefs.applyingRemote = false
    }

    /// Limpa TODO rastro local da conta: perfil, configs, lembretes,
    /// notificacoes, badge, Live Activity. Guest comeca do zero.
    func wipeLocalAccount() {
        token = nil; username = nil; guest = false
        UserDefaults.standard.removeObject(forKey: "lembre.username")
        UserDefaults.standard.set(false, forKey: "lembre.guest")
        try? FileManager.default.removeItem(at: fileURL)
        // arquivo guest NAO e tocado: e separado da conta (3.4)
        reminders = []
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        endLive(doneTitle: nil)
        prefs?.resetAccount()
        updateBadge()
        status = ""; toast = nil
    }
    func logout() {
        let t = token
        Task {
            var req = URLRequest(url: URL(string: apiBase + "/logout")!)
            req.httpMethod = "POST"
            if let t { req.setValue("Bearer \(t)", forHTTPHeaderField: "authorization") }
            _ = try? await URLSession.shared.data(for: req)
        }
        wipeLocalAccount()
    }

    func pull(mergeLocal: Bool = false) async {
        guard loggedIn else { return }
        do {
            let data = try await request("/data", method: "GET", auth: true)
            let resp = try JSONDecoder.lembre.decode(DataResponse.self, from: data)
            if let remote = resp.reminders {
                if mergeLocal {
                    reminders = Store.mergeByID(local: reminders, remote: remote)
                } else {
                    reminders = remote
                }
                persist(push: false)
                status = "Sync \u{2713}"
            } else if let err = resp.error {
                status = err
            }
        } catch {
            status = "Sync \u{2717}"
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

    /// Merge por ID: vence updatedAt mais nova; tombstone recente vence
    /// copia antiga (exclusao nao ressuscita). Tombstone >90d e podado.
    static func mergeByID(local: [Reminder], remote: [Reminder]) -> [Reminder] {
        var byID: [String: Reminder] = [:]
        for r in remote { byID[r.id] = r }
        for r in local {
            if let cur = byID[r.id] {
                if r.updatedAt >= cur.updatedAt { byID[r.id] = r }
            } else { byID[r.id] = r }
        }
        let cutoff = Date().addingTimeInterval(-90 * 24 * 3600)
        return byID.values
            .filter { !($0.deleted && $0.updatedAt < cutoff) }
            .sorted { $0.date < $1.date }
    }

    func pushNow() async {
        guard loggedIn else { return }
        // Retry com backoff (1s/2s/4s): rede falhando nao perde a mudanca;
        // ela continua na lista local e o proximo persist tenta de novo.
        for attempt in 0..<3 {
            do {
                let body = try JSONEncoder.lembre.encode(
                    DataPayload(merge: true, reminders: reminders))
                let data = try await request("/data", method: "PUT", body: body, auth: true)
                if let resp = try? JSONDecoder.lembre.decode(DataResponse.self, from: data),
                   let merged = resp.reminders {
                    reminders = Store.mergeByID(local: reminders, remote: merged)
                    persist(push: false)
                }
                status = "Sync \u{2713}"
                return
            } catch {
                if attempt < 2 {
                    try? await Task.sleep(nanoseconds: UInt64(1 << attempt) * 1_000_000_000)
                }
            }
        }
        status = "Sync \u{2717}"
    }

    func syncNow() async {
        guard loggedIn else { status = "Sync: entra numa conta"; return }
        busy = true; defer { busy = false }
        await pullProfile()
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
        guard prefs?.notifyDue != false else { updateBadge(); return }
        for r in reminders where !r.deleted && !r.done && r.date > Date().addingTimeInterval(-120) {
            let content = UNMutableNotificationContent()
            content.title = "[ Lembre ]"
            content.body = r.title
            if !r.note.isEmpty { content.subtitle = r.note }
            if prefs?.soundOn != false { content.sound = .default }
            content.interruptionLevel = .timeSensitive
            content.categoryIdentifier = "LEMBRE"
            content.threadIdentifier = "lembre"
            let trigger: UNNotificationTrigger
            if r.date <= Date() {
                // Hora ja chegou (ex.: criada pra agora): avisa em 1s.
                trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
            } else {
                let comps = Calendar.current.dateComponents(
                    [.year, .month, .day, .hour, .minute, .second], from: r.date)
                trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            }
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
                    .font(.scaled(16, weight: .bold, design: .monospaced))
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
    @State private var spin = false
    @Namespace private var tabNS

    var body: some View {
        ZStack {
            lembreBG.ignoresSafeArea()
            if prefs.dust > 0 {
                Text(Dust.text)
                    .font(.scaled(10, design: .monospaced))
                    .foregroundStyle(.white.opacity(prefs.dust == 1 ? 0.05 : 0.11))
                    .lineSpacing(2).fixedSize().allowsHitTesting(false)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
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
                    // Nada cortado seco: conteudo desvanece + blur gradual
                    // ao passar sob header/homebar (prints do Pan, 3.3).
                    .mask(
                        LinearGradient(stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black, location: 0.055),
                            .init(color: .black, location: 0.945),
                            .init(color: .clear, location: 1),
                        ], startPoint: .top, endPoint: .bottom)
                    )
                    .overlay(alignment: .top) { edgeBlur(top: true) }
                    .overlay(alignment: .bottom) { edgeBlur(top: false) }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                    homeBar
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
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
                            .font(.scaled(13, weight: .medium, design: .monospaced))
                            .foregroundStyle(lembreText).lineLimit(2)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .frame(maxWidth: 520)
                    .trueGlass(.capsule, tint: prefs.accent.opacity(0.3), interactive: false)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 92)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .animation(prefs.anim, value: store.toast)
        .animation(prefs.anim, value: tab)
        .preferredColorScheme(.dark)
        .onAppear {
            store.prefs = prefs
            prefs.onAccountChange = { [weak store] in store?.accountPrefsChanged() }
            spin = true
            store.setupNotifications()
        }
        .onChange(of: store.celebrate) { _, new in
            burstID = new
            Task {
                try? await Task.sleep(nanoseconds: 1_100_000_000)
                if burstID == new { burstID = 0 }
            }
        }
        .onChange(of: prefs.effectiveLang) { _, _ in
            store.setupNotifications()
            store.reschedule()
        }
        .task {
            store.prefs = prefs
            if store.loggedIn { await store.pullProfile(); await store.pull(mergeLocal: false) }
            else if store.guest { store.continueAsGuest() }
        }
    }

    /// Faixa de blur que nasce e morre em gradiente (sem linha dura).
    private func edgeBlur(top: Bool) -> some View {
        Rectangle()
            .fill(.ultraThinMaterial)
            .frame(height: 44)
            .mask(LinearGradient(
                colors: top ? [.black, .clear] : [.clear, .black],
                startPoint: .top, endPoint: .bottom))
            .allowsHitTesting(false)
    }

    private var header: some View {
        HStack {
            Button { withAnimation(prefs.anim) { tab = 0 }; prefs.buzz() } label: {
                Text("[LBR]")
                    .font(.scaled(20, weight: .medium, design: .monospaced))
                    .foregroundStyle(lembreText)
                    .padding(.horizontal, 16).frame(minHeight: 44)
                    .liquidGlass(.capsule)
            }.buttonStyle(PressStyle(enabled: prefs.animations))
            Spacer(minLength: 8)
            if !store.status.isEmpty {
                Text(store.status)
                    .font(.scaled(11, design: .monospaced))
                    .foregroundStyle(lembreMuted)
                    .lineLimit(1).truncationMode(.tail)
                    .layoutPriority(-1)
            }
            Button { withAnimation(prefs.anim) { tab = 1 }; prefs.buzz() } label: {
                ZStack(alignment: .bottomTrailing) {
                    AvatarView(prefs: prefs, size: 48)
                        .overlay(
                            Circle()
                                .strokeBorder(style: StrokeStyle(lineWidth: 1.4, dash: [3, 5]))
                                .foregroundStyle(prefs.accent.opacity(store.loggedIn ? 0.85 : 0.25))
                                .frame(width: 56, height: 56)
                                .rotationEffect(.degrees(spin && prefs.animations ? 360 : 0))
                                .animation(prefs.animations
                                           ? .linear(duration: 14).repeatForever(autoreverses: false)
                                           : nil, value: spin)
                        )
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
                Button { withAnimation(prefs.animations ? .snappy(duration: 0.28) : nil) { tab = i }; prefs.buzz() } label: {
                    Text(label)
                        .font(.scaled(14, weight: .semibold, design: .monospaced))
                        .foregroundStyle(tab == i ? .white : .white.opacity(0.45))
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity).frame(minHeight: 48)
                        .background {
                            if tab == i {
                                Capsule().fill(prefs.accent.opacity(0.38))
                                    .matchedGeometryEffect(id: "tabPill", in: tabNS)
                            }
                        }
                        .trueGlass(.capsule)
                }.buttonStyle(PressStyle(enabled: prefs.animations))
            }
        }
        .padding(6)
        .trueGlass(.capsule, interactive: false)
    }
}

struct AvatarView: View {
    @ObservedObject var prefs: Prefs
    var size: CGFloat
    var body: some View {
        Group {
            if let data = prefs.photoData, let img = UIImage(data: data) {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                Image(systemName: prefs.avatar)
                    .font(.scaled(size * 0.5, weight: .light))
                    .foregroundStyle(prefs.accent)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .liquidGlass(.circle, tint: prefs.accent.opacity(0.25))
    }
}

// MARK: Login (favorito do Pan — mantido, + idiomas + entrada animada)

struct LoginView: View {
    @ObservedObject var store: Store
    @ObservedObject var prefs: Prefs
    @State private var email = ""
    @State private var password = ""
    @State private var code = ""
    @State private var register = false
    @State private var appeared = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                langRow
                Spacer(minLength: 24)
                Text("[ Lembre ]")
                    .font(.scaled(34, weight: .medium, design: .monospaced))
                    .foregroundStyle(lembreText)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .offset(y: appeared ? 0 : 14).opacity(appeared ? 1 : 0)
                Text("INSTRUMENT ACCESS")
                    .font(.scaled(11, weight: .semibold, design: .monospaced))
                    .tracking(2.4).foregroundStyle(lembreMuted)
                    .offset(y: appeared ? 0 : 14).opacity(appeared ? 1 : 0)
                Text(prefs.t("tagline"))
                    .font(.scaled(13, design: .monospaced))
                    .foregroundStyle(lembreMuted)
                    .multilineTextAlignment(.center)
                    .offset(y: appeared ? 0 : 14).opacity(appeared ? 1 : 0)

                VStack(spacing: 12) {
                    TextField("", text: $email,
                              prompt: Text(register ? prefs.t("user") : prefs.t("emailOrUser"))
                                .foregroundStyle(.white.opacity(0.62)))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .font(.scaled(16, design: .monospaced))
                        .foregroundStyle(lembreText)
                        .padding(.horizontal, 18).frame(minHeight: 54)
                        .liquidGlass(.rounded(19), interactive: false)
                    SecureField("", text: $password,
                                prompt: Text(prefs.t("pass"))
                                    .foregroundStyle(.white.opacity(0.62)))
                        .textContentType(register ? .newPassword : .password)
                        .font(.scaled(16, design: .monospaced))
                        .foregroundStyle(lembreText)
                        .padding(.horizontal, 18).frame(minHeight: 54)
                        .liquidGlass(.rounded(19), interactive: false)
                    if register && store.awaitingCode {
                        TextField(prefs.t("code"), text: $code)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .font(.scaled(20, weight: .bold, design: .monospaced))
                            .foregroundStyle(lembreText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 18).frame(minHeight: 54)
                            .liquidGlass(.rounded(19), tint: prefs.accent.opacity(0.25), interactive: false)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .padding(.top, 8)
                .offset(y: appeared ? 0 : 18).opacity(appeared ? 1 : 0)

                Button {
                    Task {
                        if register && store.awaitingCode {
                            await store.verifyCode(email: email, code: code)
                        } else if register {
                            await store.requestCode(email: email, password: password)
                        } else {
                            await store.login(identifier: email, password: password)
                        }
                    }
                } label: {
                    Text(store.busy ? "[ ... ]"
                         : (register ? (store.awaitingCode ? prefs.t("verify") : prefs.t("sendCode"))
                                     : prefs.t("enter")))
                        .font(.scaled(15, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity).frame(minHeight: 54)
                        .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
                }.buttonStyle(PressStyle(enabled: prefs.animations)).disabled(store.busy)

                if register && store.awaitingCode {
                    Button {
                        Task { await store.requestCode(email: email, password: password) }
                    } label: {
                        Text(prefs.t("resend"))
                            .font(.scaled(13, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.7))
                            .padding(.horizontal, 16).frame(minHeight: 40)
                            .liquidGlass(.capsule)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }

                Button {
                    withAnimation(prefs.anim) { register.toggle(); store.awaitingCode = false }
                    prefs.buzz()
                } label: {
                    Text(register ? prefs.t("haveAccount") : prefs.t("firstTime"))
                        .font(.scaled(13, weight: register ? .regular : .bold, design: .monospaced))
                        .foregroundStyle(register ? .white.opacity(0.7) : .black)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, 16).frame(minHeight: 42)
                        .liquidGlass(.capsule, tint: register ? nil : prefs.accent.opacity(0.9))
                }.buttonStyle(PressStyle(enabled: prefs.animations))

                if !store.status.isEmpty {
                    Text(store.status)
                        .font(.scaled(12, design: .monospaced))
                        .foregroundStyle(prefs.accent)
                        .multilineTextAlignment(.center)
                        .transition(.opacity)
                }

                Spacer(minLength: 24)
                Button { store.continueAsGuest() } label: {
                    Text(prefs.t("guest"))
                        .font(.scaled(12, design: .monospaced))
                        .foregroundStyle(lembreMuted)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, 14).frame(minHeight: 36)
                        .liquidGlass(.capsule)
                }.buttonStyle(PressStyle(enabled: prefs.animations))
            }
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .animation(prefs.animations ? .snappy(duration: 0.30) : nil, value: appeared)
        .animation(prefs.anim, value: store.awaitingCode)
        .onAppear { appeared = true }
    }

    private var langRow: some View {
        HStack(spacing: 5) {
            langChip(label: "SYS", selected: prefs.followSystemLang) {
                prefs.followSystemLang = true
            }
            ForEach(Lang.allCases, id: \.self) { lang in
                langChip(label: lang.label,
                         selected: !prefs.followSystemLang && prefs.lang == lang) {
                    prefs.lang = lang; prefs.followSystemLang = false
                }
            }
        }
    }
    private func langChip(label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(prefs.anim) { action() }
            prefs.buzz()
        } label: {
            Text(label)
                .font(.scaled(11, weight: .bold, design: .monospaced))
                .foregroundStyle(selected ? .black : .white.opacity(0.65))
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity).frame(minHeight: 28)
                .liquidGlass(.capsule, tint: selected ? prefs.accent.opacity(0.9) : nil)
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }
}

/// Assinatura do [ Lembre ]: a orbita do dia. Um ponto [ * ] gira o
/// relogio de 24h; o arco aceso e o caminho ate o proximo lembrete.
/// Atualiza 1x/min, so transform — leve.
struct OrbitDayView: View {
    @ObservedObject var store: Store
    @ObservedObject var prefs: Prefs
    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { ctx in
            let cal = Calendar.current
            let mins = Double(cal.component(.hour, from: ctx.date) * 60
                              + cal.component(.minute, from: ctx.date))
            let dayFrac = mins / 1440
            let next = store.next
            let delta = next.map { $0.date.timeIntervalSince(ctx.date) }
            let overdue = (delta ?? 1) <= 0
            HStack(spacing: 16) {
                ZStack {
                    Circle().stroke(.white.opacity(0.10), lineWidth: 5)
                    // arco ate o proximo; atravessa meia-noite em 2 trechos (3.4)
                    if let next, let delta {
                        if overdue {
                            // atrasado: arco do horario dele ate agora, vermelho
                            let from = frac(of: next.date, cal: cal)
                            arc(from: from, to: dayFrac, color: .red.opacity(0.85))
                        } else if delta >= 86400 {
                            Circle().stroke(prefs.accent.opacity(0.35), lineWidth: 5)
                        } else {
                            let endFrac = dayFrac + delta / 86400
                            if endFrac <= 1 {
                                arc(from: dayFrac, to: endFrac, color: prefs.accent)
                            } else {
                                arc(from: dayFrac, to: 1, color: prefs.accent)
                                arc(from: 0, to: endFrac - 1, color: prefs.accent)
                            }
                        }
                    }
                    // pontos dos lembretes de hoje no anel
                    ForEach(store.visible.filter { !$0.done && cal.isDateInToday($0.date) }) { r in
                        Circle().fill(r.date <= ctx.date ? .red.opacity(0.9) : .white.opacity(0.85))
                            .frame(width: 5, height: 5)
                            .offset(y: -31)
                            .rotationEffect(.degrees(frac(of: r.date, cal: cal) * 360))
                    }
                    ForEach(Array([("00", 0.0), ("06", 90.0), ("12", 180.0), ("18", 270.0)].enumerated()), id: \.offset) { _, pair in
                        let label = pair.0; let deg = pair.1
                        Text(label)
                            .font(.scaled(7, weight: .semibold, design: .monospaced))
                            .foregroundStyle(lembreMuted)
                            .offset(y: -40)
                            .rotationEffect(.degrees(deg))
                    }
                    Text("[ * ]")
                        .font(.scaled(13, weight: .bold, design: .monospaced))
                        .foregroundStyle(overdue ? .red : prefs.accent)
                    Circle().fill(.white)
                        .frame(width: 7, height: 7)
                        .shadow(color: prefs.accent, radius: 5)
                        .offset(y: -31)
                        .rotationEffect(.degrees(dayFrac * 360))
                }
                .frame(width: 88, height: 88)
                VStack(alignment: .leading, spacing: 3) {
                    Text(nextLabel(ctx.date))
                        .font(.scaled(14, weight: .semibold, design: .monospaced))
                        .foregroundStyle(overdue ? .red.opacity(0.95) : .white).lineLimit(2)
                    Text("\(Int(dayFrac * 100))% do dia · [ * ]")
                        .font(.scaled(11, design: .monospaced))
                        .foregroundStyle(lembreMuted)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18).padding(.vertical, 12)
            .liquidGlass(.rounded(24), interactive: false)
            .animation(prefs.anim, value: store.next?.id)
        }
    }
    private func frac(of date: Date, cal: Calendar) -> Double {
        Double(cal.component(.hour, from: date) * 60 + cal.component(.minute, from: date)) / 1440
    }
    @ViewBuilder
    private func arc(from: Double, to: Double, color: Color) -> some View {
        if to > from {
            Circle()
                .trim(from: CGFloat(from), to: CGFloat(min(to, 1)))
                .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(0.55), radius: 6)
        } else {
            // arco que cruza o topo (meia-noite / atrasado de ontem)
            Circle()
                .trim(from: CGFloat(from), to: 1)
                .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(0.55), radius: 6)
            Circle()
                .trim(from: 0, to: CGFloat(max(to, 0.001)))
                .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(0.55), radius: 6)
        }
    }
    private func nextLabel(_ now: Date) -> String {
        guard let n = store.next else { return prefs.t("allDone") }
        let d = n.date.timeIntervalSince(now)
        if d <= 0 {
            let late = -d
            let h = Int(late) / 3600, m = (Int(late) % 3600) / 60
            let when = h >= 24 ? "\(h / 24)d" : (h > 0 ? "\(h)h\(String(format: "%02d", m))" : "\(max(m, 1))min")
            return "\(prefs.t("overdue")) \(when): \(n.title)"
        }
        if d >= 86400 {
            return "em \(Int(d / 86400))d: \(n.title)"
        }
        let h = Int(d) / 3600, m = (Int(d) % 3600) / 60
        let when = h > 0 ? "\(h)h\(String(format: "%02d", m))" : "\(max(m, 1))min"
        let tomorrow = Calendar.current.isDateInTomorrow(n.date) ? " · \(prefs.t("tomorrow"))" : ""
        return "em \(when)\(tomorrow): \(n.title)"
    }
}

// MARK: Home — relogio digital + saudacao + progresso + lembretes

struct HomeView: View {
    @ObservedObject var store: Store
    @ObservedObject var prefs: Prefs
    var goMake: () -> Void

    private var visibleRows: [Reminder] {
        store.visible.filter {
            $0.id != store.next?.id && (prefs.showDone || !$0.done)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                greeting.padding(.top, 16)
                digitalClock
                OrbitDayView(store: store, prefs: prefs)
                progressBar
                if let next = store.next {
                    nextCard(next)
                    HStack(spacing: 12) {
                        glassButton(prefs.t("doneBtn"), tint: prefs.accent.opacity(0.85), dark: true) {
                            withAnimation(prefs.anim) { store.toggle(next) }
                        }
                        Menu {
                            Button("5 min") { store.snooze(next, minutes: 5) }
                            Button("15 min") { store.snooze(next, minutes: 15) }
                            Button("1h") { store.snooze(next, minutes: 60) }
                            Button(prefs.t("afterLunch")) {
                                store.snooze(next, to: HomeView.afterLunch(),
                                             label: prefs.t("afterLunch"))
                            }
                            Button(prefs.t("tomorrowMorning")) {
                                store.snooze(next, to: HomeView.tomorrowMorning(),
                                             label: prefs.t("tomorrowMorning"))
                            }
                        } label: {
                            Text("[SNOOZE]")
                                .font(.scaled(14, weight: .bold, design: .monospaced))
                                .foregroundStyle(lembreText)
                                .lineLimit(1).minimumScaleFactor(0.55)
                                .padding(.horizontal, 6)
                                .frame(maxWidth: .infinity).frame(minHeight: 50)
                                .liquidGlass(.capsule)
                        }
                        glassButton(prefs.t("liveStart"), tint: nil, dark: false) {
                            store.startLive()
                        }
                    }
                } else {
                    emptyCard
                }
                ForEach(Array(visibleRows.enumerated()), id: \.element.id) { idx, r in
                    row(r)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .animation(prefs.animations
                                   ? .snappy(duration: 0.26).delay(min(Double(idx) * 0.04, 0.3))
                                   : nil, value: visibleRows.count)
                }
                Color.clear.frame(height: 8)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 2)
        }
    }

    private var greeting: some View {
        let hour = Calendar.current.component(.hour, from: Date())
        let key = hour < 5 ? "evening" : (hour < 12 ? "morning" : (hour < 18 ? "afternoon" : "evening"))
        let name = prefs.displayName.trimmingCharacters(in: .whitespaces)
        return VStack(spacing: 2) {
            Text(name.isEmpty ? "\(prefs.t(key)) *" : "\(prefs.t(key)), \(name) *")
                .font(.scaled(15, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center).lineLimit(2)
            if !prefs.bio.trimmingCharacters(in: .whitespaces).isEmpty {
                Text(prefs.bio)
                    .font(.scaled(11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.55)).lineLimit(1)
            }
        }
    }

    private var progressBar: some View {
        let total = max(store.visible.count, 1)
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
                 : "\(store.doneCount)/\(store.visible.count) \(prefs.t("taskDone")) · \(store.pendingCount) \(prefs.t("remaining"))")
                .font(.scaled(11, design: .monospaced))
                .foregroundStyle(lembreMuted)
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
                        .font(.scaled(76, weight: .light, design: .rounded))
                        .foregroundStyle(lembreText)
                        .lineLimit(1).minimumScaleFactor(0.45)
                        .contentTransition(.numericText())
                    if prefs.showSeconds {
                        Text(String(format: "%02d", c.second ?? 0))
                            .font(.scaled(26, weight: .light, design: .monospaced))
                            .foregroundStyle(prefs.accent)
                            .contentTransition(.numericText())
                    }
                    if !prefs.hour24 {
                        Text(h24 < 12 ? "AM" : "PM")
                            .font(.scaled(15, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }
                .animation(prefs.animations ? .snappy(duration: 0.3) : nil, value: c.second)
                Text(dayLabel(weekday: c.weekday ?? 1, day: c.day ?? 1, month: c.month ?? 1))
                    .font(.scaled(12, design: .monospaced))
                    .tracking(1.4)
                    .foregroundStyle(lembreMuted)
            }
        }
    }

    private func dayLabel(weekday: Int, day: Int, month: Int) -> String {
        let names = L.weekdays(prefs.effectiveLang)
        return "\(names[min(max(weekday, 1), 7)]) · \(day)/\(month)"
    }

    private func nextCard(_ r: Reminder) -> some View {
        HStack(spacing: 14) {
            Image(systemName: r.icon)
                .font(.scaled(24, weight: .light))
                .foregroundStyle(lembreText)
                .frame(width: 58, height: 58)
                .liquidGlass(.rounded(19), tint: palette[r.color % palette.count].opacity(0.4))
            VStack(alignment: .leading, spacing: 3) {
                Text(prefs.t("next")).font(.scaled(10, weight: .semibold, design: .monospaced))
                    .tracking(1.6).foregroundStyle(lembreMuted)
                Text(r.title).font(.scaled(17, weight: .medium)).foregroundStyle(lembreText)
                    .lineLimit(2).minimumScaleFactor(0.8)
                Text((r.note.isEmpty ? timeLabel(r.date) : "\(timeLabel(r.date)) · \(r.note)")
                     + (r.isRecurring ? " · ↻ \(prefs.t(r.repeatRule))" : ""))
                    .font(.scaled(13)).foregroundStyle(.white.opacity(0.55)).lineLimit(1)
            }
            Spacer(minLength: 4)
            Text(shortTime(r.date))
                .font(.scaled(20, weight: .light, design: .rounded))
                .foregroundStyle(lembreText)
        }
        .padding(16)
        .liquidGlass(.rounded(26), interactive: false)
    }

    private var emptyCard: some View {
        Button { goMake() } label: {
            VStack(spacing: 8) {
                Text(prefs.t("allClear"))
                    .font(.scaled(20, weight: .semibold, design: .monospaced))
                    .foregroundStyle(lembreText)
                Text(prefs.t("dayYours"))
                    .font(.scaled(13, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.55))
                Text(prefs.t("createFirst"))
                    .font(.scaled(12, weight: .bold, design: .monospaced))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16).frame(minHeight: 40)
                    .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
                    .padding(.top, 6)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 30)
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }

    private func row(_ r: Reminder) -> some View {
        HStack(spacing: 12) {
            Button { withAnimation(prefs.anim) { store.toggle(r) } } label: {
                Image(systemName: r.done ? "checkmark.circle.fill" : "circle")
                    .font(.scaled(20, weight: .light))
                    .foregroundStyle(r.done ? prefs.accent : .white.opacity(0.6))
                    .symbolEffect(.bounce, value: r.done)
                    .frame(width: 40, height: 40)
                    .liquidGlass(.circle, tint: r.done ? prefs.accent.opacity(0.35) : nil)
            }.buttonStyle(PressStyle(enabled: prefs.animations))
            RoundedRectangle(cornerRadius: 2)
                .fill(palette[r.color % palette.count]).frame(width: 3, height: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(r.title).font(.scaled(16))
                    .foregroundStyle(.white.opacity(r.done ? 0.4 : 0.92))
                    .strikethrough(r.done, color: prefs.accent)
                    .lineLimit(1).truncationMode(.tail)
                Text((r.note.isEmpty ? timeLabel(r.date) : "\(timeLabel(r.date)) · \(r.note)")
                     + (r.isRecurring ? " · ↻" : ""))
                    .font(.scaled(12)).foregroundStyle(lembreMuted).lineLimit(1)
            }
            Spacer(minLength: 2)
            Image(systemName: r.icon)
                .font(.scaled(13, weight: .light))
                .foregroundStyle(.white.opacity(0.4))
            Text(shortTime(r.date)).font(.scaled(15, design: .monospaced))
                .foregroundStyle(.white.opacity(0.55))
                .lineLimit(1).fixedSize(horizontal: true, vertical: false)
            Button { withAnimation(prefs.anim) { store.delete(r) } } label: {
                Text("[x]").font(.scaled(12, design: .monospaced))
                    .foregroundStyle(lembreMuted)
                    .frame(width: 38, height: 38)
                    .liquidGlass(.circle)
            }.buttonStyle(PressStyle(enabled: prefs.animations))
        }
        .padding(.horizontal, 10).padding(.vertical, 6).frame(minHeight: 60)
        .liquidGlass(.rounded(19), interactive: false)
    }

    private func glassButton(_ label: String, tint: Color?, dark: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).font(.scaled(14, weight: .bold, design: .monospaced))
                .foregroundStyle(dark ? .black : .white)
                .lineLimit(1).minimumScaleFactor(0.55)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity).frame(minHeight: 50)
                .liquidGlass(.capsule, tint: tint)
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }

    private func shortTime(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        let h24 = c.hour ?? 0
        let h = prefs.hour24 ? h24 : ((h24 + 11) % 12) + 1
        return String(format: "%02d:%02d", h, c.minute ?? 0)
    }
    static func afterLunch(now: Date = Date()) -> Date {
        let cal = Calendar.current
        var d = cal.date(bySettingHour: 13, minute: 0, second: 0, of: now) ?? now
        if d <= now { d = cal.date(byAdding: .day, value: 1, to: d) ?? d }
        return d
    }
    static func tomorrowMorning(now: Date = Date()) -> Date {
        let cal = Calendar.current
        let tomorrow = cal.date(byAdding: .day, value: 1, to: now) ?? now
        return cal.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow) ?? tomorrow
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
    @State private var repeatRule = "none"
    @State private var weekdays: Set<Int> = []

    var body: some View {
        VStack(spacing: 10) {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Text("[MAKE] · PRECISION INPUT").font(.scaled(13, weight: .semibold, design: .monospaced))
                    .tracking(1.6).foregroundStyle(lembreMuted).padding(.top, 18)
                sectionLabel("[01] " + prefs.t("what"))
                // Titulo e a estrela: tipografia grande, sem capsula.
                TextField("", text: $title, axis: .vertical,
                          prompt: Text(prefs.t("what"))
                            .foregroundStyle(lembreMuted))
                    .font(.scaled(30, weight: .semibold)).foregroundStyle(lembreText)
                    .lineLimit(1...3)
                    .padding(.vertical, 10)
                Rectangle().fill(.white.opacity(0.18)).frame(height: 1)
                // Nota discreta, secundaria.
                TextField("", text: $note,
                          prompt: Text(prefs.t("note"))
                            .foregroundStyle(lembreMuted))
                    .font(.scaled(14)).foregroundStyle(.white.opacity(0.85))
                    .padding(.vertical, 4)

                sectionLabel("[02] " + prefs.t("when"))
                VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(dateSummary)
                        .font(.scaled(26, weight: .light, design: .rounded))
                        .foregroundStyle(lembreText).lineLimit(1).minimumScaleFactor(0.6)
                    Text(timeSummary)
                        .font(.scaled(26, weight: .semibold, design: .monospaced))
                        .foregroundStyle(lembreText).lineLimit(1)
                }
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
                    .labelsHidden()
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(16)
                .liquidGlass(.rounded(24), interactive: false)

                sectionLabel("[03] " + prefs.t("repeat"))
                HStack(spacing: 8) {
                    ForEach(Array([("none", prefs.t("once")), ("daily", prefs.t("daily")),
                             ("weekly", prefs.t("weekly"))].enumerated()), id: \.offset) { _, pair in
                        let rule = pair.0; let label = pair.1
                        Button {
                            withAnimation(prefs.anim) {
                                repeatRule = rule
                                if rule == "weekly" && weekdays.isEmpty {
                                    weekdays = [Calendar.current.component(.weekday, from: date)]
                                }
                            }
                            prefs.buzz()
                        } label: {
                            Text(label)
                                .font(.scaled(12, weight: .bold, design: .monospaced))
                                .foregroundStyle(repeatRule == rule ? .black : .white.opacity(0.75))
                                .lineLimit(1).minimumScaleFactor(0.6)
                                .frame(maxWidth: .infinity).frame(minHeight: 40)
                                .liquidGlass(.capsule,
                                             tint: repeatRule == rule ? prefs.accent.opacity(0.9) : nil)
                        }.buttonStyle(PressStyle(enabled: prefs.animations))
                    }
                }
                if repeatRule == "weekly" {
                    HStack(spacing: 6) {
                        ForEach(1...7, id: \.self) { day in
                            Button {
                                withAnimation(prefs.anim) {
                                    if weekdays.contains(day) {
                                        if weekdays.count > 1 { weekdays.remove(day) }
                                    } else { weekdays.insert(day) }
                                }
                                prefs.buzz()
                            } label: {
                                Text(String(L.weekdays(prefs.effectiveLang)[day].prefix(1)))
                                    .font(.scaled(12, weight: .bold, design: .monospaced))
                                    .foregroundStyle(weekdays.contains(day) ? .black : .white.opacity(0.65))
                                    .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                                    .liquidGlass(.circle,
                                                 tint: weekdays.contains(day) ? prefs.accent.opacity(0.9) : nil)
                            }.buttonStyle(PressStyle(enabled: prefs.animations))
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                VStack(alignment: .leading, spacing: 12) {
                sectionLabel("[04] " + prefs.t("icon") + " / " + prefs.t("color"))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                    ForEach(reminderIcons, id: \.self) { name in
                        Button {
                            withAnimation(prefs.anim) { icon = name }
                            prefs.buzz()
                        } label: {
                            Image(systemName: name)
                                .font(.scaled(17, weight: .light))
                                .foregroundStyle(icon == name ? .black : .white.opacity(0.75))
                                .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                                .liquidGlass(.circle, tint: icon == name ? prefs.accent.opacity(0.9) : nil)
                        }.buttonStyle(PressStyle(enabled: prefs.animations))
                    }
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                    ForEach(palette.indices, id: \.self) { i in
                        Button {
                            withAnimation(prefs.anim) { color = i }
                            prefs.buzz()
                        } label: {
                            Circle().fill(palette[i]).frame(width: 26, height: 26)
                                .overlay(Circle().strokeBorder(.white, lineWidth: color == i ? 2 : 0))
                                .scaleEffect(color == i && prefs.animations ? 1.12 : 1)
                                .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                                .liquidGlass(.circle, tint: color == i ? palette[i].opacity(0.45) : nil)
                        }.buttonStyle(PressStyle(enabled: prefs.animations))
                    }
                }

                }
                .padding(16)
                .liquidGlass(.rounded(24), interactive: false)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 2)
            .padding(.bottom, 12)
        }
        // Salvar sempre visivel, fora do scroll.
        VStack(spacing: 6) {
                Button {
                    let name = title.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else { return }
                    store.requestNotifications()
                    store.add(Reminder(title: name,
                                       note: note.trimmingCharacters(in: .whitespaces),
                                       date: date, color: color, icon: icon,
                                       repeatRule: repeatRule,
                                       weekdays: repeatRule == "weekly" ? Array(weekdays).sorted() : []))
                    title = ""; note = ""; repeatRule = "none"; weekdays = []
                    done()
                } label: {
                    Text(prefs.t("save"))
                        .font(.scaled(15, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black)
                        .lineLimit(1).minimumScaleFactor(0.55)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity).frame(minHeight: 54)
                        .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
                }.buttonStyle(PressStyle(enabled: prefs.animations))
                .opacity(title.trimmingCharacters(in: .whitespaces).isEmpty ? 0.45 : 1)
                .animation(prefs.anim, value: title.isEmpty)

                Text(store.loggedIn ? prefs.t("saveCloud") : prefs.t("guestSaved"))
                    .font(.scaled(11, design: .monospaced))
                    .foregroundStyle(lembreMuted)
        }
        .padding(.bottom, 4)
        }
    }

    private var dateSummary: String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return prefs.t("today") }
        if cal.isDateInTomorrow(date) { return prefs.t("tomorrow") }
        let c = cal.dateComponents([.day, .month], from: date)
        return "\(c.day ?? 1)/\(c.month ?? 1)"
    }
    private var timeSummary: String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.scaled(10, weight: .semibold, design: .monospaced))
            .tracking(1.6).foregroundStyle(lembreMuted)
    }

    private func quickChip(_ label: String, action: @escaping () -> Void) -> some View {
        Button { withAnimation(prefs.anim) { action() }; prefs.buzz() } label: {
            Text(label)
                .font(.scaled(12, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity).frame(minHeight: 38)
                .liquidGlass(.capsule)
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }
}

// MARK: Settings — perfil + idiomas + configs

struct SettingsView: View {
    @ObservedObject var store: Store
    @ObservedObject var prefs: Prefs
    @State private var photoItem: PhotosPickerItem?
    @State private var confirmingDelete = false
    @State private var deletePassword = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("[STNGS]").font(.scaled(13, weight: .semibold, design: .monospaced))
                        .tracking(1.6).foregroundStyle(lembreMuted)
                    Text("System Configuration")
                        .font(.scaled(26, weight: .semibold)).foregroundStyle(lembreText)
                }
                .padding(.top, 18)

                profileCard
                groupHeader(prefs.t("preferences"))
                languageCard
                notifCard
                appearanceCard
                behaviorCard
                groupHeader(prefs.t("account"))
                accountCard

                if !store.status.isEmpty {
                    Text(store.status).font(.scaled(12, design: .monospaced))
                        .foregroundStyle(prefs.accent)
                }

                Text("[LBR] LEMBRE · 3.4\nfeito pra lembrar. [ * ]")
                    .font(.scaled(11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.35))
                    .padding(.top, 10)
                Color.clear.frame(height: 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 2)
        }
    }

    // Perfil personalizavel
    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(prefs.t("profile"))
            HStack(spacing: 14) {
                AvatarView(prefs: prefs, size: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text(prefs.displayName.isEmpty
                         ? (store.username ?? prefs.t("noAccount"))
                         : prefs.displayName)
                        .font(.scaled(18, weight: .semibold)).foregroundStyle(lembreText)
                    Text(store.username ?? prefs.t("noAccount"))
                        .font(.scaled(12, design: .monospaced))
                        .foregroundStyle(lembreMuted)
                        .lineLimit(1).truncationMode(.middle)
                    if !prefs.bio.isEmpty {
                        Text(prefs.bio).font(.scaled(12))
                            .foregroundStyle(prefs.accent.opacity(0.9)).lineLimit(1)
                    }
                }
                Spacer()
            }
            TextField(prefs.t("displayName"), text: $prefs.displayName)
                .onSubmit { store.pushProfile() }
                .font(.scaled(15)).foregroundStyle(lembreText)
                .padding(.horizontal, 16).frame(minHeight: 48)
                .liquidGlass(.rounded(17), interactive: false)
            TextField(prefs.t("bio"), text: $prefs.bio)
                .onSubmit { store.pushProfile() }
                .font(.scaled(14)).foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 16).frame(minHeight: 44)
                .liquidGlass(.rounded(17), interactive: false)

            HStack(spacing: 8) {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Text(prefs.t("photo"))
                        .font(.scaled(13, weight: .bold, design: .monospaced))
                        .foregroundStyle(lembreText)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity).frame(minHeight: 44)
                        .liquidGlass(.capsule)
                }
                if prefs.photoData != nil {
                    Button {
                        prefs.photoData = nil; store.pushProfile(); prefs.buzz()
                    } label: {
                        Text(prefs.t("removePhoto"))
                            .font(.scaled(12, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.65))
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .padding(.horizontal, 12).frame(minHeight: 44)
                            .liquidGlass(.capsule)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        prefs.photoData = img.lembreJPEG(maxSide: 512)
                        store.pushProfile(); prefs.buzz(success: true)
                    }
                }
            }

            Text(prefs.t("avatar").uppercased())
                .font(.scaled(10, weight: .semibold, design: .monospaced))
                .tracking(1.4).foregroundStyle(lembreMuted)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                ForEach(avatarSymbols, id: \.self) { name in
                    Button {
                        withAnimation(prefs.anim) { prefs.avatar = name; prefs.photoData = nil }
                        store.pushProfile()
                        prefs.buzz()
                    } label: {
                        Image(systemName: name)
                            .font(.scaled(18, weight: .light))
                            .foregroundStyle(prefs.avatar == name ? .black : .white.opacity(0.75))
                            .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                            .liquidGlass(.circle, tint: prefs.avatar == name ? prefs.accent.opacity(0.9) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }

            Text(prefs.t("accent").uppercased())
                .font(.scaled(10, weight: .semibold, design: .monospaced))
                .tracking(1.4).foregroundStyle(lembreMuted)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                ForEach(palette.indices, id: \.self) { i in
                    Button {
                        withAnimation(prefs.anim) { prefs.accentIdx = i }
                        store.pushProfile()
                        prefs.buzz()
                    } label: {
                        Circle().fill(palette[i]).frame(width: 24, height: 24)
                            .overlay(Circle().strokeBorder(.white, lineWidth: prefs.accentIdx == i ? 2 : 0))
                            .scaleEffect(prefs.accentIdx == i && prefs.animations ? 1.15 : 1)
                            .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                            .liquidGlass(.circle, tint: prefs.accentIdx == i ? palette[i].opacity(0.45) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
            Text(prefs.t("profileLocal"))
                .font(.scaled(10, design: .monospaced))
                .foregroundStyle(.white.opacity(0.35))
        }
        .card(prefs)
    }

    private var languageCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(prefs.t("language"))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                langButton(label: "SYS · " + prefs.t("systemLang"), selected: prefs.followSystemLang) {
                    prefs.followSystemLang = true
                }
                ForEach(Lang.allCases, id: \.self) { lang in
                    langButton(label: lang.label,
                               selected: !prefs.followSystemLang && prefs.lang == lang) {
                        prefs.lang = lang; prefs.followSystemLang = false
                    }
                }
            }
            Text(prefs.effectiveLang.flagName)
                .font(.scaled(11, design: .monospaced))
                .foregroundStyle(lembreMuted)
        }
        .padding(.vertical, 4)
    }
    private func langButton(label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(prefs.anim) { action() }
            prefs.buzz()
        } label: {
            Text(label)
                .font(.scaled(13, weight: .bold, design: .monospaced))
                .foregroundStyle(selected ? .black : .white.opacity(0.65))
                .lineLimit(1).minimumScaleFactor(0.55)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity).frame(minHeight: 44)
                .liquidGlass(.capsule, tint: selected ? prefs.accent.opacity(0.9) : nil)
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }

    private var notifCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(prefs.t("notifs"))
            toggleRow(prefs.t("notifyDue"), isOn: $prefs.notifyDue) { store.reschedule() }
            toggleRow(prefs.t("notifyDone"), isOn: $prefs.notifyDone)
            toggleRow(prefs.t("sound"), isOn: $prefs.soundOn) { store.reschedule() }
            toggleRow(prefs.t("badge"), isOn: $prefs.badgeOn) { store.reschedule() }
            settingButton(prefs.t("allowNotif"), tint: nil, dark: false) {
                store.requestNotifications()
                prefs.buzz()
            }
        }
        .padding(.vertical, 4)
    }

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(prefs.t("appearance"))
            toggleRow(prefs.t("animations"), isOn: $prefs.animations)
            toggleRow(prefs.t("haptics"), isOn: $prefs.haptics)
            toggleRow(prefs.t("showSeconds"), isOn: $prefs.showSeconds)
            toggleRow(prefs.t("hour24"), isOn: $prefs.hour24)
            HStack {
                Text(prefs.t("dust")).font(.scaled(14)).foregroundStyle(.white.opacity(0.9)).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 8)
                ForEach(Array([prefs.t("off"), prefs.t("low"), prefs.t("high")].enumerated()), id: \.offset) { i, label in
                    Button {
                        withAnimation(prefs.anim) { prefs.dust = i }
                        prefs.buzz()
                    } label: {
                        Text(label)
                            .font(.scaled(11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(prefs.dust == i ? .black : .white.opacity(0.65))
                            .padding(.horizontal, 12).frame(minHeight: 34)
                            .liquidGlass(.capsule, tint: prefs.dust == i ? prefs.accent.opacity(0.9) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
            .padding(.horizontal, 14).frame(minHeight: 52)
            .liquidGlass(.rounded(17), interactive: false)
        }
        .padding(.vertical, 4)
    }

    private var behaviorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(prefs.t("behavior"))
            HStack {
                Text(prefs.t("snoozeMin")).font(.scaled(14)).foregroundStyle(.white.opacity(0.9)).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 8)
                ForEach([5, 9, 15, 30], id: \.self) { mins in
                    Button {
                        withAnimation(prefs.anim) { prefs.snoozeMin = mins }
                        prefs.buzz()
                        store.setupNotifications()
                    } label: {
                        Text("\(mins)")
                            .font(.scaled(12, weight: .bold, design: .monospaced))
                            .foregroundStyle(prefs.snoozeMin == mins ? .black : .white.opacity(0.65))
                            .frame(width: 42, height: 34)
                            .liquidGlass(.capsule, tint: prefs.snoozeMin == mins ? prefs.accent.opacity(0.9) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
            .padding(.horizontal, 14).frame(minHeight: 52)
            .liquidGlass(.rounded(17), interactive: false)
            toggleRow(prefs.t("showDone"), isOn: $prefs.showDone)
            toggleRow(prefs.t("liveAuto"), isOn: $prefs.liveAuto)
            settingButton("[ LIVE ACTIVITY ]", tint: nil, dark: false) { store.startLive() }
        }
        .padding(.vertical, 4)
    }

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(prefs.t("account"))
            Text(store.username ?? prefs.t("noAccount"))
                .font(.scaled(17, weight: .medium)).foregroundStyle(lembreText)
                .lineLimit(1).truncationMode(.middle)
            Text(store.loggedIn ? prefs.t("cloudData") : prefs.t("localData"))
                .font(.scaled(12)).foregroundStyle(lembreMuted)
            if store.loggedIn {
                settingButton(prefs.t("syncNow"), tint: prefs.accent.opacity(0.85), dark: true) {
                    Task { await store.syncNow() }
                }
                settingButton(prefs.t("logout"), tint: nil, dark: false) { store.logout() }
                if confirmingDelete {
                    Text(prefs.t("deleteWarn"))
                        .font(.scaled(12)).foregroundStyle(.red.opacity(0.9))
                    SecureField(prefs.t("pass"), text: $deletePassword)
                        .font(.scaled(15, design: .monospaced)).foregroundStyle(lembreText)
                        .padding(.horizontal, 16).frame(minHeight: 48)
                        .liquidGlass(.rounded(17), interactive: false)
                    settingButton(prefs.t("deleteAccount"), tint: .red.opacity(0.85), dark: false) {
                        Task {
                            if await store.deleteAccount(password: deletePassword) {
                                confirmingDelete = false; deletePassword = ""
                            }
                        }
                    }
                    settingButton(prefs.t("cancel"), tint: nil, dark: false) {
                        confirmingDelete = false; deletePassword = ""
                    }
                } else {
                    settingButton(prefs.t("deleteAccount"), tint: .red.opacity(0.35), dark: false) {
                        withAnimation(prefs.anim) { confirmingDelete = true }
                    }
                }
            } else {
                settingButton(prefs.t("loginBtn"), tint: prefs.accent.opacity(0.85), dark: true) {
                    store.guest = false
                    UserDefaults.standard.set(false, forKey: "lembre.guest")
                }
            }
        }
        .card(prefs)
    }

    private func groupHeader(_ text: String) -> some View {
        Text(text).font(.scaled(12, weight: .bold, design: .monospaced))
            .tracking(2).foregroundStyle(.white.opacity(0.85))
            .padding(.top, 14)
    }
    private func sectionTitle(_ text: String) -> some View {
        Text(text).font(.scaled(10, weight: .semibold, design: .monospaced))
            .tracking(1.6).foregroundStyle(lembreMuted)
    }

    private func toggleRow(_ label: String, isOn: Binding<Bool>,
                           onChange: @escaping () -> Void = {}) -> some View {
        Button {
            withAnimation(prefs.anim) { isOn.wrappedValue.toggle() }
            prefs.buzz()
            onChange()
        } label: {
            HStack {
                Text(label).font(.scaled(14)).foregroundStyle(.white.opacity(0.9))
                    .lineLimit(2).minimumScaleFactor(0.75)
                Spacer(minLength: 8)
                Text(isOn.wrappedValue ? "[x]" : "[ ]")
                    .font(.scaled(14, weight: .bold, design: .monospaced))
                    .foregroundStyle(isOn.wrappedValue ? .black : .white.opacity(0.55))
                    .frame(width: 52, height: 34)
                    .liquidGlass(.capsule, tint: isOn.wrappedValue ? prefs.accent.opacity(0.9) : nil)
            }
            .padding(.horizontal, 14).frame(minHeight: 52)
            .liquidGlass(.rounded(17), interactive: false)
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }

    private func settingButton(_ label: String, tint: Color?, dark: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).font(.scaled(14, weight: .bold, design: .monospaced))
                .foregroundStyle(dark ? .black : .white)
                .lineLimit(1).minimumScaleFactor(0.55)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity).frame(minHeight: 52)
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

extension UIImage {
    /// Foto de perfil leve: max 512px, JPEG 0.8 (sync rapido, sem lag).
    func lembreJPEG(maxSide: CGFloat) -> Data? {
        let scale = min(1, maxSide / max(size.width, size.height))
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
        return resized.jpegData(compressionQuality: 0.8)
    }
}

#Preview { ContentView() }

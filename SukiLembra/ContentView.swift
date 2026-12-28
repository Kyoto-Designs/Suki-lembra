import SwiftUI
import Combine
import UserNotifications
import ActivityKit
import PhotosUI
import AuthenticationServices
#if canImport(UIKit)
import UIKit
#endif

// MARK: - [ Lembre ] 4.2 i18n total + Memory Link link/codigo + Apple ID
// 4.1 OTA + conta sem email (sobre 4.0/3.2-fixed)
// OTA: config remota (GitHub ota.json, fallback Cloudflare /ota) muda
// anuncio/tagline/versao nova sem IPA novo. iOS nao troca binario OTA:
// codigo novo = IPA novo, app avisa e abre o link da release.
// Base 3.2 (a melhor, Pan) + P0: icone [ L ] valido, notificacoes por
// diff com IDs estaveis, persistencia com backup, sync/delete testados.
// UI 4.0 sobre a 3.2: tokens, grafite solido, glass so interativo,
// Home editorial + Memory Signal, MAKE titulo protagonista.
// mais configs, animacoes leves, Live Activity. Login + MAKE (favoritos
// do Pan) mantidos; tudo botao Liquid Glass oficial.
// Performance: relogio 1x/s (so texto), fundo ASCII estatico 1x,
// animacoes so transform/opacity, sync so quando muda. Nada por frame.
// Backend: lembre-api.pages.dev (Sync).

private let apiBase = "https://lembre-api.lembre-pan.workers.dev"
// OTA secreto/facil: editar ota.json no GitHub -> app pega na abertura.
// URL nao aparece na UI. Fallback: Cloudflare /ota (mesmo JSON).
private let otaURLs = [
    "https://raw.githubusercontent.com/Kyoto-Designs/Suki-lembra/main/ota.json",
    apiBase + "/ota",
]
struct OTAConfig: Codable, Equatable {
    var configVersion: Int = 1
    var announcement: String = ""
    var tagline: String = ""
    var latestVersion: String = ""
    var latestBuild: Int = 0
    var ipaUrl: String = ""
    var updateNotes: String = ""
    var socialEnabled: Bool = true
}
extension View {
    /// Tocar fora de qualquer caixa fecha o teclado (sem bloquear botoes/scroll).
    func dismissKeyboardOnTap() -> some View {
        simultaneousGesture(TapGesture().onEnded {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                            to: nil, from: nil, for: nil)
        })
    }
}

// Tokens 4.0 Digital Instrument — Lime Balanced
enum D {
    static let bg = Color(red: 0.063, green: 0.067, blue: 0.063)       // #101110
    static let surface = Color(red: 0.098, green: 0.110, blue: 0.098)  // #191C19
    static let elevated = Color(red: 0.145, green: 0.165, blue: 0.145) // #252A25
    static let lime = Color(red: 0.776, green: 0.953, blue: 0.416)     // #C6F36A
    static let paper = Color(red: 0.941, green: 0.941, blue: 0.914)    // #F0F0E9
    static let muted = Color(red: 0.573, green: 0.596, blue: 0.561)    // #92988F
}

private let palette: [Color] = [
    Color(red: 0.776, green: 0.953, blue: 0.416), // #C6F36A lime 4.0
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
        dict[key]?[lang.rawValue] ?? dict[key]?["en"] ?? key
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
        "user": ["pt": "usuario (sem email)", "en": "username (no email)", "de": "Benutzername", "it": "nome utente", "es": "usuario"],
        "emailOrUser": ["pt": "usuario", "en": "username", "de": "Benutzername", "it": "nome utente", "es": "usuario"],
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
        "social": ["pt": "SOCIAL", "en": "SOCIAL", "de": "SOZIAL", "it": "SOCIAL", "es": "SOCIAL"],
        "needAccount": ["pt": "entra numa conta pra usar Social (chat + Memory Link)", "en": "log in to use Social (chat + Memory Link)", "de": "Anmelden fuer Social", "it": "accedi per Social", "es": "entra para Social"],

        "updateOta": ["pt": "[ ATUALIZAR OTA ]", "en": "[ UPDATE OTA ]", "de": "[ OTA AKTUALISIEREN ]", "it": "[ AGGIORNA OTA ]", "es": "[ ACTUALIZAR OTA ]"],
        "deviceIdentity": ["pt": "contas neste aparelho", "en": "accounts on this device", "de": "Konten auf diesem Geraet", "it": "account su questo dispositivo", "es": "cuentas en este dispositivo"],
        "replaceAfter": ["pt": "substituicao apos cooldown 7d", "en": "replacement after 7d cooldown", "de": "Ersatz nach 7d Cooldown", "it": "sostituzione dopo cooldown 7g", "es": "sustitucion tras cooldown 7d"],
        "replaceAccount": ["pt": "[ SUBSTITUIR CONTA (COOLDOWN 7D) ]", "en": "[ REPLACE ACCOUNT (7D COOLDOWN) ]", "de": "[ KONTO ERSETZEN (7D) ]", "it": "[ SOSTITUISCI ACCOUNT (7G) ]", "es": "[ SUSTITUIR CUENTA (7D) ]"],
        "madeToRemember": ["pt": "feito pra lembrar.", "en": "made to remember.", "de": "gemacht zum Merken.", "it": "fatto per ricordare.", "es": "hecho para recordar."],
        "socialPaused": ["pt": "[ SOCIAL pausado ]", "en": "[ SOCIAL paused ]", "de": "[ SOCIAL pausiert ]", "it": "[ SOCIAL in pausa ]", "es": "[ SOCIAL pausado ]"],
        "newVersion": ["pt": "nova versao %@ disponivel — toca pra baixar o IPA", "en": "new version %@ available — tap to download the IPA", "de": "neue Version %@ verfuegbar — tippen fuer IPA", "it": "nuova versione %@ disponibile — tocca per IPA", "es": "nueva version %@ disponible — toca para IPA"],
        "shareWith": ["pt": "[ * ] compartilhar com %@", "en": "[ * ] share with %@", "de": "[ * ] teilen mit %@", "it": "[ * ] condividi con %@", "es": "[ * ] compartir con %@"],
        "inviteUser": ["pt": "usuario da pessoa", "en": "person's username", "de": "Benutzername der Person", "it": "nome utente della persona", "es": "usuario de la persona"],
        "invite": ["pt": "[ CONVIDAR ]", "en": "[ INVITE ]", "de": "[ EINLADEN ]", "it": "[ INVITA ]", "es": "[ INVITAR ]"],
        "noLink": ["pt": "nenhum link ainda. convida alguem e compartilha so os lembretes que tu escolher.", "en": "no link yet. invite someone and share only the reminders you choose.", "de": "noch kein Link. Lade jemanden ein und teile nur gewaehlte Erinnerungen.", "it": "nessun link. invita qualcuno e condividi solo i promemoria scelti.", "es": "sin link aun. invita a alguien y comparte solo los elegidos."],
        "accept": ["pt": "[ ACEITAR ]", "en": "[ ACCEPT ]", "de": "[ ANNEHMEN ]", "it": "[ ACCETTA ]", "es": "[ ACEPTAR ]"],
        "addReminder": ["pt": "[ + LEMBRETE ]", "en": "[ + REMINDER ]", "de": "[ + ERINNERUNG ]", "it": "[ + PROMEMORIA ]", "es": "[ + RECORDATORIO ]"],
        "revoke": ["pt": "[ REVOGAR ]", "en": "[ REVOKE ]", "de": "[ WIDERRUFEN ]", "it": "[ REVOCA ]", "es": "[ REVOCAR ]"],
        "pending": ["pt": "pendente", "en": "pending", "de": "ausstehend", "it": "in attesa", "es": "pendiente"],
        "accepted": ["pt": "aceito", "en": "accepted", "de": "akzeptiert", "it": "accettato", "es": "aceptado"],
        "rejected": ["pt": "recusado", "en": "rejected", "de": "abgelehnt", "it": "rifiutato", "es": "rechazado"],
        "globalChat": ["pt": "CHAT GLOBAL", "en": "GLOBAL CHAT", "de": "GLOBALER CHAT", "it": "CHAT GLOBALE", "es": "CHAT GLOBAL"],
        "refresh": ["pt": "[ ATUALIZAR ]", "en": "[ REFRESH ]", "de": "[ AKTUALISIEREN ]", "it": "[ AGGIORNA ]", "es": "[ ACTUALIZAR ]"],
        "chatNote": ["pt": "publico pra quem tem conta. sem email exposto. denuncia esconde com 3 reports; bloquear some na hora.", "en": "public for account holders. no email exposed. 3 reports hide a message; blocking hides instantly.", "de": "oeffentlich fuer Konten. keine E-Mail sichtbar. 3 Meldungen verstecken; Blockieren sofort.", "it": "pubblico per chi ha account. nessuna email esposta. 3 segnalazioni nascondono; bloccare subito.", "es": "publico para cuentas. sin email expuesto. 3 denuncias ocultan; bloquear al instante."],
        "noMessages": ["pt": "nenhuma mensagem ainda. diz oi *", "en": "no messages yet. say hi *", "de": "noch keine Nachrichten. sag hallo *", "it": "nessun messaggio. di ciao *", "es": "sin mensajes aun. di hola *"],
        "you": ["pt": "tu", "en": "you", "de": "du", "it": "tu", "es": "tu"],
        "block": ["pt": "[ BLOQUEAR ]", "en": "[ BLOCK ]", "de": "[ BLOCKIEREN ]", "it": "[ BLOCCA ]", "es": "[ BLOQUEAR ]"],
        "message": ["pt": "mensagem...", "en": "message...", "de": "Nachricht...", "it": "messaggio...", "es": "mensaje..."],
        "send": ["pt": "[ ENVIAR ]", "en": "[ SEND ]", "de": "[ SENDEN ]", "it": "[ INVIA ]", "es": "[ ENVIAR ]"],
        "myInvite": ["pt": "MEU LINK DE CONVITE", "en": "MY INVITE LINK", "de": "MEIN EINLADUNGSLINK", "it": "IL MIO LINK INVITO", "es": "MI LINK DE INVITACION"],
        "createInvite": ["pt": "[ CRIAR LINK ]", "en": "[ CREATE LINK ]", "de": "[ LINK ERSTELLEN ]", "it": "[ CREA LINK ]", "es": "[ CREAR LINK ]"],
        "copy": ["pt": "[ COPIAR ]", "en": "[ COPY ]", "de": "[ KOPIEREN ]", "it": "[ COPIA ]", "es": "[ COPIAR ]"],
        "share": ["pt": "[ COMPARTILHAR ]", "en": "[ SHARE ]", "de": "[ TEILEN ]", "it": "[ CONDIVIDI ]", "es": "[ COMPARTIR ]"],
        "copied": ["pt": "[ * ] link copiado", "en": "[ * ] link copied", "de": "[ * ] Link kopiert", "it": "[ * ] link copiato", "es": "[ * ] link copiado"],
        "inviteHint": ["pt": "manda o link ou codigo pra pessoa. ela entra na conta, cola em [SOCIAL] e voces conectam. vale 7 dias, 1 uso.", "en": "send the link or code. they log in, paste it in [SOCIAL], and you connect. valid 7 days, 1 use.", "de": "Sende Link oder Code. Person meldet sich an, fuegt in [SOCIAL] ein. 7 Tage, 1x.", "it": "invia link o codice. accede, incolla in [SOCIAL] e vi collegate. 7 giorni, 1 uso.", "es": "envia link o codigo. entra, pega en [SOCIAL] y se conectan. 7 dias, 1 uso."],
        "haveCode": ["pt": "TENHO UM CODIGO/LINK", "en": "I HAVE A CODE/LINK", "de": "ICH HABE EINEN CODE/LINK", "it": "HO UN CODICE/LINK", "es": "TENGO UN CODIGO/LINK"],
        "pasteCode": ["pt": "cola codigo ou link", "en": "paste code or link", "de": "Code oder Link einfuegen", "it": "incolla codice o link", "es": "pega codigo o link"],
        "join": ["pt": "[ CONECTAR ]", "en": "[ CONNECT ]", "de": "[ VERBINDEN ]", "it": "[ COLLEGA ]", "es": "[ CONECTAR ]"],
        "inviteShareText": ["pt": "conecta comigo no [ Lembre ] Memory Link: %@", "en": "connect with me on [ Lembre ] Memory Link: %@", "de": "verbinde dich mit mir im [ Lembre ] Memory Link: %@", "it": "collegati con me su [ Lembre ] Memory Link: %@", "es": "conectate conmigo en [ Lembre ] Memory Link: %@"],
        "appleLogin": ["pt": "[ ENTRAR COM APPLE ID ]", "en": "[ SIGN IN WITH APPLE ID ]", "de": "[ MIT APPLE ID ANMELDEN ]", "it": "[ ACCEDI CON APPLE ID ]", "es": "[ ENTRAR CON APPLE ID ]"],
        "appleNote": ["pt": "Apple ID precisa entitlement no certificado; se falhar, entra com usuario/senha.", "en": "Apple ID needs the entitlement in the signing cert; if it fails, use username/password.", "de": "Apple ID braucht Entitlement im Zertifikat; sonst Benutzername/Passwort.", "it": "Apple ID richiede entitlement nel certificato; altrimenti utente/password.", "es": "Apple ID necesita entitlement en el certificado; si falla, usuario/contrasena."],
        "errUserMin": ["pt": "usuario: minimo 3 caracteres", "en": "username: at least 3 characters", "de": "Benutzername: mind. 3 Zeichen", "it": "nome utente: min. 3 caratteri", "es": "usuario: minimo 3 caracteres"],
        "errPassMin": ["pt": "senha: minimo 6 caracteres", "en": "password: at least 6 characters", "de": "Passwort: mind. 6 Zeichen", "it": "password: min. 6 caratteri", "es": "contrasena: minimo 6 caracteres"],
        "errUserFormat": ["pt": "usuario: 3-24 letras/numeros . _ -", "en": "username: 3-24 letters/numbers . _ -", "de": "Benutzername: 3-24 Buchstaben/Zahlen . _ -", "it": "nome utente: 3-24 lettere/numeri . _ -", "es": "usuario: 3-24 letras/numeros . _ -"],
        "errTryAgain": ["pt": "nao deu, tenta de novo", "en": "that did not work, try again", "de": "hat nicht geklappt, nochmal", "it": "non ha funzionato, riprova", "es": "no funciono, intenta de nuevo"],
        "errOffline": ["pt": "sem conexao, tenta de novo", "en": "no connection, try again", "de": "keine Verbindung, nochmal", "it": "nessuna connessione, riprova", "es": "sin conexion, intenta de nuevo"],
        "errEmail": ["pt": "email invalido", "en": "invalid email", "de": "ungueltige E-Mail", "it": "email non valida", "es": "email invalido"],
        "errCode": ["pt": "codigo errado", "en": "wrong code", "de": "falscher Code", "it": "codice errato", "es": "codigo incorrecto"],
        "errSyncLogin": ["pt": "Sync: entra numa conta", "en": "Sync: log in first", "de": "Sync: erst anmelden", "it": "Sync: accedi prima", "es": "Sync: entra primero"],
        "toastCooldown": ["pt": "[ * ] cooldown de substituicao iniciado (7 dias)", "en": "[ * ] replacement cooldown started (7 days)", "de": "[ * ] Ersatz-Cooldown gestartet (7 Tage)", "it": "[ * ] cooldown sostituzione iniziato (7 giorni)", "es": "[ * ] cooldown de sustitucion iniciado (7 dias)"],
        "toastReported": ["pt": "[ ! ] denunciado, obrigado", "en": "[ ! ] reported, thanks", "de": "[ ! ] gemeldet, danke", "it": "[ ! ] segnalato, grazie", "es": "[ ! ] denunciado, gracias"],
        "toastBlocked": ["pt": "[ x ] usuario bloqueado", "en": "[ x ] user blocked", "de": "[ x ] Nutzer blockiert", "it": "[ x ] utente bloccato", "es": "[ x ] usuario bloqueado"],
        "toastInviteSent": ["pt": "[ * ] convite Memory Link enviado", "en": "[ * ] Memory Link invite sent", "de": "[ * ] Memory-Link-Einladung gesendet", "it": "[ * ] invito Memory Link inviato", "es": "[ * ] invitacion Memory Link enviada"],
        "toastShared": ["pt": "[ * ] compartilhado: %@", "en": "[ * ] shared: %@", "de": "[ * ] geteilt: %@", "it": "[ * ] condiviso: %@", "es": "[ * ] compartido: %@"],
        "toastLiveOff": ["pt": "Live Activity desligada nos Ajustes do iOS", "en": "Live Activity is off in iOS Settings", "de": "Live Activity ist in iOS-Einstellungen aus", "it": "Live Activity disattivata nelle Impostazioni iOS", "es": "Live Activity desactivada en Ajustes iOS"],
        "toastLiveFail": ["pt": "Live Activity nao iniciou", "en": "Live Activity did not start", "de": "Live Activity startete nicht", "it": "Live Activity non avviata", "es": "Live Activity no inicio"],
        "toastConnected": ["pt": "[ * ] Memory Link conectado", "en": "[ * ] Memory Link connected", "de": "[ * ] Memory Link verbunden", "it": "[ * ] Memory Link collegato", "es": "[ * ] Memory Link conectado"],
        "toastInviteReady": ["pt": "[ * ] link de convite pronto", "en": "[ * ] invite link ready", "de": "[ * ] Einladungslink bereit", "it": "[ * ] link invito pronto", "es": "[ * ] link de invitacion listo"],
        "hello": ["pt": "ola", "en": "hi", "de": "hallo", "it": "ciao", "es": "hola"],
    ]
}

// MARK: Preferencias + perfil (locais, UserDefaults)

@MainActor
final class Prefs: ObservableObject {
    private let ud = UserDefaults.standard
    @Published var lang: Lang { didSet { ud.set(lang.rawValue, forKey: "lembre.lang") } }
    @Published var followSystemLang: Bool { didSet { ud.set(followSystemLang, forKey: "lembre.followSystemLang") } }
    @Published var photoData: Data? { didSet { ud.set(photoData, forKey: "lembre.photoData") } }
    @Published var notifyDue: Bool { didSet { ud.set(notifyDue, forKey: "lembre.notifyDue") } }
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
        // Padrao: seguir o idioma do sistema (migracao 3.2 liga uma vez).
        followSystemLang = d.object(forKey: "lembre.followSystemLang") as? Bool ?? true
        lang = Lang(rawValue: d.string(forKey: "lembre.lang") ?? "") ?? Prefs.systemLang
        photoData = d.data(forKey: "lembre.photoData")
        notifyDue = d.object(forKey: "lembre.notifyDue") as? Bool ?? true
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

    static var systemLang: Lang {
        for pref in Locale.preferredLanguages {
            let code = String(pref.prefix(2)).lowercased()
            if let l = Lang(rawValue: code) { return l }
        }
        return .en
    }
    var effectiveLang: Lang { followSystemLang ? Prefs.systemLang : lang }
    /// Apaga perfil local (delete account): foto/nome/bio/avatar/cor.
    func resetAccount() {
        photoData = nil; displayName = ""; bio = ""
        avatar = "person.crop.circle"; accentIdx = 0
    }
    var accent: Color { palette[((accentIdx % palette.count) + palette.count) % palette.count] }
    var anim: Animation? { animations ? .snappy(duration: 0.32) : nil }
    func t(_ key: String) -> String { L.t(key, effectiveLang) }
    func fmt(_ key: String, _ arg: String) -> String { String(format: t(key), arg) }
    /// Erros do servidor vem em PT (backend); traduz os conhecidos.
    func serverError(_ raw: String?) -> String {
        guard let raw, !raw.isEmpty else { return t("errTryAgain") }
        let map: [String: String] = [
            "conta nao encontrada": "errTryAgain", "senha errada": "errCode",
            "este usuario ja existe, entra": "haveAccount",
            "este email ja tem conta, entra": "haveAccount",
            "usuario: 3-24 letras/numeros . _ -": "errUserFormat",
            "senha minima 6 caracteres": "errPassMin",
            "email invalido": "errEmail", "codigo errado": "errCode",
            "codigo expirado, pede outro": "errCode",
            "sessao invalida": "errSyncLogin",
            "destinatario invalido": "errTryAgain",
            "conta nao encontrada (confere email/usuario exato)": "errTryAgain",
            "ja existe convite/link com essa pessoa": "accepted",
            "convite nao encontrado": "errCode",
            "link/lembrete invalido": "errTryAgain",
            "codigo de convite invalido ou expirado": "errCode",
            "nao podes conectar contigo mesmo": "errTryAgain",
            "apple token invalido": "errTryAgain",
            "mensagem vazia": "message", "links demais (anti-spam)": "errTryAgain",
            "spam detectado": "errTryAgain",
            "calma: 1 mensagem a cada 3s": "errTryAgain",
            "limite de 30 mensagens/hora": "errTryAgain",
            "mensagem nao encontrada": "noMessages",
            "envio de email ainda nao configurado no servidor": "errOffline",
            "espera 1 minuto pra pedir outro codigo": "errTryAgain",
            "muitos codigos, tenta daqui a 1 hora": "errTryAgain",
            "muitas tentativas, pede outro codigo": "errCode",
            "rota nao encontrada": "errTryAgain",
            "deviceId invalido": "errTryAgain",
        ]
        if let k = map[raw] { return t(k) }
        if raw.contains("ja tem 2 contas") { return t("deviceIdentity") + " 2/2" }
        return raw
    }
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
    func liquidGlass(_ shape: GlassShape, tint: Color? = nil, interactive: Bool = true) -> some View {
        if !interactive {
            // 4.0: card/campo = grafite solido + divisoria fina.
            // Liquid Glass fica so pra homebar/botoes/flutuantes.
            return AnyView(self
                .background(D.surface, in: anyShape(shape))
                .background((tint ?? .clear).opacity(tint == nil ? 0 : 0.22), in: anyShape(shape))
                .overlay(anyShape(shape).stroke(D.paper.opacity(0.09), lineWidth: 1)))
        }
        if #available(iOS 26.0, *) {
            return AnyView(self.glassEffect(glassValue(tint: tint, interactive: interactive), in: anyShape(shape)))
        } else {
            return AnyView(self.background(.ultraThinMaterial, in: anyShape(shape))
                .background((tint ?? .clear).opacity(tint == nil ? 0 : 0.35), in: anyShape(shape))
                .overlay(anyShape(shape).stroke(D.paper.opacity(0.12), lineWidth: 1)))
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


// Edge soft (GPT/Pan): conteudo desvanece sob barras, sem corte seco.
// iOS 26: scrollEdgeEffectStyle(.soft) oficial; antes: mascara gradiente.
extension View {
    func softEdges() -> some View {
        if #available(iOS 26.0, *) {
            return AnyView(self.scrollEdgeEffectStyle(.soft, for: [.top, .bottom]))
        } else {
            return AnyView(self.mask(LinearGradient(stops: [
                .init(color: .clear, location: 0),
                .init(color: .black, location: 0.045),
                .init(color: .black, location: 0.955),
                .init(color: .clear, location: 1)],
                startPoint: .top, endPoint: .bottom)))
        }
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


struct ChatMsg: Codable, Identifiable, Equatable {
    var id: String; var author: String; var authorId: String
    var text: String; var at: Double; var mine: Bool?
}
struct ChatResponse: Decodable { var messages: [ChatMsg]?; var error: String? }
struct ChatPostResponse: Decodable { var ok: Bool?; var message: ChatMsg?; var error: String? }
struct LinkRec: Codable, Identifiable, Equatable {
    var id: String; var other: String; var otherName: String
    var status: String; var direction: String; var shared: [Reminder]
}
struct LinksResponse: Decodable { var links: [LinkRec]?; var error: String? }
struct LinkResponse: Decodable { var ok: Bool?; var link: LinkRec?; var error: String? }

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
        let rawID = response.notification.request.identifier
        guard !rawID.hasPrefix("done-") else { return }
        // IDs estaveis "lembre-<id>" (legado sem prefixo tambem aceito)
        let id = rawID.hasPrefix("lembre-") ? String(rawID.dropFirst(7)) : rawID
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

// MARK: Store (local + Sync)

@MainActor
final class Store: ObservableObject {
    @Published var reminders: [Reminder] = []
    @Published var username: String? = UserDefaults.standard.string(forKey: "lembre.username")
    @Published var guest: Bool = UserDefaults.standard.bool(forKey: "lembre.guest")
    @Published var status: String = ""
    @Published var awaitingCode = false
    @Published var ota = OTAConfig()
    @Published var otaStatus = ""
    var currentBuild: Int { Int(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0") ?? 0 }
    var updateAvailable: Bool { ota.latestBuild > currentBuild && !ota.ipaUrl.isEmpty }
    /// Busca config remota (GitHub -> Cloudflare), cache local offline.
    func fetchOTA() async {
        if let cached = UserDefaults.standard.data(forKey: "lembre.ota"),
           let cfg = try? JSONDecoder().decode(OTAConfig.self, from: cached) { ota = cfg }
        for u in otaURLs {
            guard let url = URL(string: u) else { continue }
            var req = URLRequest(url: url)
            req.cachePolicy = .reloadIgnoringLocalCacheData
            req.timeoutInterval = 8
            if let (data, resp) = try? await URLSession.shared.data(for: req),
               (resp as? HTTPURLResponse)?.statusCode == 200,
               let cfg = try? JSONDecoder().decode(OTAConfig.self, from: data) {
                ota = cfg
                UserDefaults.standard.set(data, forKey: "lembre.ota")
                otaStatus = "OTA \u{2713} v\(cfg.configVersion)"
                return
            }
        }
        otaStatus = "OTA \u{2717}"
    }
    @Published var busy = false
    @Published var toast: String? = nil
    @Published var chat: [ChatMsg] = []
    @Published var links: [LinkRec] = []
    @Published var deviceSlots: Int = 0
    @Published var deviceCooldown: Double = 0
    @Published var inviteCode: String = ""
    @Published var inviteURL: String = ""
    var deviceId: String {
        if let v = UserDefaults.standard.string(forKey: "lembre.deviceId") { return v }
        let v = UUID().uuidString
        UserDefaults.standard.set(v, forKey: "lembre.deviceId")
        return v
    }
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
    private var backupURL: URL {
        fileURL.appendingPathExtension("bak")
    }

    init() {
        // Principal; se corromper, cai pro backup da ultima escrita boa.
        for url in [fileURL, backupURL] {
            if let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder.lembre.decode([Reminder].self, from: data) {
                reminders = decoded
                break
            }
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
            // Backup da versao anterior boa antes de sobrescrever.
            if let old = try? Data(contentsOf: fileURL),
               (try? JSONDecoder.lembre.decode([Reminder].self, from: old)) != nil {
                try? old.write(to: backupURL, options: .atomic)
            }
            try? data.write(to: fileURL,
                            options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
        scheduleNotifications()
        updateBadge()
        if push && loggedIn { schedulePush() }
    }

    func add(_ r: Reminder) {
        reminders.append(r); persist()
        prefs?.buzz()
        showToast("[ * ] \(prefs?.t("saved") ?? "saved"): \(r.title)")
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
            showToast("[ ✓ ] \(prefs?.t("taskDone") ?? "done"): \(title)")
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
        // Tombstone local: exclusao offline nao ressuscita no pull-merge.
        var dead = Set(UserDefaults.standard.stringArray(forKey: "lembre.deletedIDs") ?? [])
        dead.insert(r.id)
        UserDefaults.standard.set(Array(dead.suffix(500)), forKey: "lembre.deletedIDs")
        reminders.removeAll { $0.id == r.id }; persist()
        prefs?.buzz()
        showToast("[ x ] \(prefs?.t("deleted") ?? "deleted"): \(r.title)")
        updateLive()
    }

    // MARK: API

    private struct AuthResponse: Decodable { var ok: Bool?; var token: String?; var username: String?; var email: String?; var error: String?; var code: String? }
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

    private func finishAuth(token tok: String, name: String) async {
        token = tok; username = name; guest = false; awaitingCode = false
        UserDefaults.standard.set(name, forKey: "lembre.username")
        UserDefaults.standard.set(false, forKey: "lembre.guest")
        status = "Sync \u{2713}"
        prefs?.buzz(success: true)
        await pull(mergeLocal: true)
        await pullProfile()
        if let pending = UserDefaults.standard.string(forKey: "lembre.pendingInvite"), !pending.isEmpty {
            UserDefaults.standard.removeObject(forKey: "lembre.pendingInvite")
            await redeemInvite(pending)
        }
        schedulePush()
    }

    /// Login: email (contas novas) ou usuario (contas antigas).
    func login(identifier raw: String, password: String) async {
        let id = raw.trimmingCharacters(in: .whitespaces).lowercased()
        guard id.count >= 3 else { status = prefs?.t("errUserMin") ?? "username"; return }
        guard password.count >= 6 else { status = prefs?.t("errPassMin") ?? "password"; return }
        busy = true; status = "..."
        defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["email": id, "username": id, "password": password, "deviceId": deviceId])
            let data = try await request("/login", method: "POST", body: body)
            let resp = try JSONDecoder().decode(AuthResponse.self, from: data)
            guard let tok = resp.token, let name = resp.username else {
                status = prefs?.serverError(resp.error) ?? "error"; return
            }
            await finishAuth(token: tok, name: name)
        } catch { status = prefs?.t("errOffline") ?? "offline" }
    }

    /// Criar conta 4.1: usuario + senha, SEM email/codigo.
    func register(username raw: String, password: String) async {
        let user = raw.trimmingCharacters(in: .whitespaces).lowercased()
        guard user.range(of: "^[a-z0-9._-]{3,24}$", options: .regularExpression) != nil else {
            status = prefs?.t("errUserFormat") ?? "username"; return
        }
        guard password.count >= 6 else { status = prefs?.t("errPassMin") ?? "password"; return }
        busy = true; status = "..."
        defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["username": user, "password": password, "deviceId": deviceId])
            let data = try await request("/register", method: "POST", body: body)
            let resp = try JSONDecoder().decode(AuthResponse.self, from: data)
            guard let tok = resp.token, let name = resp.username else {
                status = prefs?.serverError(resp.error) ?? "error"; return
            }
            await finishAuth(token: tok, name: name)
        } catch { status = prefs?.t("errOffline") ?? "offline" }
    }

    /// Legado (nao usado na UI 4.1): codigo por email.
    func requestCode(email raw: String, password: String) async {
        let email = raw.trimmingCharacters(in: .whitespaces).lowercased()
        guard email.contains("@"), email.contains(".") else { status = prefs?.t("errEmail") ?? "email"; return }
        guard password.count >= 6 else { status = prefs?.t("errPassMin") ?? "password"; return }
        busy = true; status = "..."
        defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["email": email, "password": password])
            let data = try await request("/auth/request-code", method: "POST", body: body)
            let resp = try JSONDecoder().decode(AuthResponse.self, from: data)
            if resp.ok == true {
                awaitingCode = true
                status = prefs?.t("codeSent") ?? "code sent"
                prefs?.buzz(success: true)
            } else {
                status = prefs?.serverError(resp.error) ?? "error"
            }
        } catch { status = prefs?.t("errOffline") ?? "offline" }
    }

    /// Criar conta passo 2: codigo de 6 digitos -> conta criada.
    func verifyCode(email raw: String, code: String) async {
        let email = raw.trimmingCharacters(in: .whitespaces).lowercased()
        busy = true; status = "..."
        defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["email": email, "code": code.trimmingCharacters(in: .whitespaces), "deviceId": deviceId])
            let data = try await request("/auth/verify", method: "POST", body: body)
            let resp = try JSONDecoder().decode(AuthResponse.self, from: data)
            guard let tok = resp.token, let name = resp.username else {
                status = prefs?.serverError(resp.error) ?? "code"; return
            }
            await finishAuth(token: tok, name: name)
        } catch { status = prefs?.t("errOffline") ?? "offline" }
    }

    /// Deletar conta pra sempre (servidor apaga conta+dados+perfil+sessoes).
    func deleteAccount(password: String) async -> Bool {
        guard loggedIn else { return false }
        busy = true; defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["password": password])
            let data = try await request("/account", method: "DELETE", body: body, auth: true)
            let resp = try JSONDecoder().decode(AuthResponse.self, from: data)
            guard resp.ok == true else { status = prefs?.serverError(resp.error) ?? "error"; return false }
            token = nil; username = nil; guest = false
            UserDefaults.standard.removeObject(forKey: "lembre.username")
            UserDefaults.standard.removeObject(forKey: "lembre.deletedIDs")
            reminders = []; persist(push: false)
            endLive()
            prefs?.resetAccount()
            status = ""
            return true
        } catch { status = prefs?.t("errOffline") ?? "offline"; return false }
    }

    // Perfil sincronizado (nome/bio/avatar/cor/foto pequena)
    private struct ProfilePayload: Codable {
        var displayName: String?; var bio: String?; var avatar: String?
        var accentIdx: Int?; var photo: String?
    }
    func pushProfile() {
        guard loggedIn, let prefs else { return }
        Task {
            let payload = ProfilePayload(displayName: prefs.displayName, bio: prefs.bio,
                                         avatar: prefs.avatar, accentIdx: prefs.accentIdx,
                                         photo: prefs.photoData?.base64EncodedString())
            if let body = try? JSONEncoder().encode(payload) {
                _ = try? await request("/profile", method: "PUT", body: body, auth: true)
            }
        }
    }
    func pullProfile() async {
        guard loggedIn, let prefs else { return }
        guard let data = try? await request("/profile", method: "GET", auth: true),
              let prof = try? JSONDecoder().decode(ProfilePayload.self, from: data) else { return }
        if let v = prof.displayName, !v.isEmpty { prefs.displayName = v }
        if let v = prof.bio, !v.isEmpty { prefs.bio = v }
        if let v = prof.avatar, !v.isEmpty { prefs.avatar = v }
        if let v = prof.accentIdx { prefs.accentIdx = v }
        if let v = prof.photo, let d = Data(base64Encoded: v) { prefs.photoData = d }
    }

    func continueAsGuest() {
        guest = true
        UserDefaults.standard.set(true, forKey: "lembre.guest")
        status = ""
    }

    func logout() {
        Task { _ = try? await request("/logout", method: "POST", auth: true) }
        endLive()
        token = nil; username = nil; guest = false
        UserDefaults.standard.removeObject(forKey: "lembre.username")
        UserDefaults.standard.set(false, forKey: "lembre.guest")
        status = ""
    }

    func pull(mergeLocal: Bool = false) async {
        guard loggedIn else { return }
        do {
            let data = try await request("/data", method: "GET", auth: true)
            let resp = try JSONDecoder.lembre.decode(DataResponse.self, from: data)
            if let remote = resp.reminders {
                let dead = Set(UserDefaults.standard.stringArray(forKey: "lembre.deletedIDs") ?? [])
                let remote = remote.filter { !dead.contains($0.id) }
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
                status = "Sync \u{2713}"
            } else if let err = resp.error {
                status = prefs?.serverError(err) ?? err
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

    func pushNow() async {
        guard loggedIn else { return }
        do {
            let body = try JSONEncoder.lembre.encode(DataPayload(reminders: reminders))
            _ = try await request("/data", method: "PUT", body: body, auth: true)
            UserDefaults.standard.removeObject(forKey: "lembre.deletedIDs")
            status = "Sync \u{2713}"
        } catch {
            status = "Sync \u{2717}"
        }
    }

    func syncNow() async {
        guard loggedIn else { status = prefs?.t("errSyncLogin") ?? "Sync"; return }
        busy = true; defer { busy = false }
        await pull(mergeLocal: true)
        await pushNow()
    }


    // MARK: Social (chat global + Memory Link + device slots)
    func loadDevice() async {
        guard loggedIn else { return }
        guard let data = try? await request("/device?deviceId=\(deviceId)", method: "GET", auth: true),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        deviceSlots = obj["slots"] as? Int ?? 0
        deviceCooldown = obj["cooldownUntil"] as? Double ?? 0
    }
    func replaceIntent() async {
        guard loggedIn else { return }
        let body = try? JSONSerialization.data(withJSONObject: ["deviceId": deviceId])
        _ = try? await request("/device/replace-intent", method: "POST", body: body, auth: true)
        await loadDevice()
        showToast(prefs?.t("toastCooldown") ?? "[ * ] cooldown")
    }
    func loadSocial() async {
        guard loggedIn else { return }
        if let data = try? await request("/chat", method: "GET", auth: true),
           let resp = try? JSONDecoder().decode(ChatResponse.self, from: data) {
            chat = resp.messages ?? []
        }
        if let data = try? await request("/link", method: "GET", auth: true),
           let resp = try? JSONDecoder.lembre.decode(LinksResponse.self, from: data) {
            links = resp.links ?? []
        }
        await loadDevice()
    }
    func sendChat(_ text: String) async {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard loggedIn, !t.isEmpty else { return }
        busy = true; defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["text": t])
            let data = try await request("/chat", method: "POST", body: body, auth: true)
            let resp = try JSONDecoder().decode(ChatPostResponse.self, from: data)
            if let m = resp.message { chat.append(m); prefs?.buzz() }
            else if let e = resp.error { showToast(prefs?.serverError(e) ?? e) }
        } catch { showToast("Sync \u{2717}") }
    }
    func reportChat(_ m: ChatMsg) async {
        let body = try? JSONSerialization.data(withJSONObject: ["id": m.id])
        _ = try? await request("/chat/report", method: "POST", body: body, auth: true)
        showToast(prefs?.t("toastReported") ?? "[ ! ]")
        await loadSocial()
    }
    func blockChat(_ m: ChatMsg) async {
        let body = try? JSONSerialization.data(withJSONObject: ["authorId": m.authorId])
        _ = try? await request("/chat/block", method: "POST", body: body, auth: true)
        chat.removeAll { $0.authorId == m.authorId }
        showToast(prefs?.t("toastBlocked") ?? "[ x ]")
    }
    func inviteLink(_ to: String) async {
        guard loggedIn else { return }
        busy = true; defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["to": to.trimmingCharacters(in: .whitespaces).lowercased()])
            let data = try await request("/link/invite", method: "POST", body: body, auth: true)
            let resp = try JSONDecoder.lembre.decode(LinkResponse.self, from: data)
            if resp.link != nil { showToast(prefs?.t("toastInviteSent") ?? "[ * ]"); prefs?.buzz(success: true) }
            else if let e = resp.error { showToast(prefs?.serverError(e) ?? e) }
        } catch { showToast("Sync \u{2717}") }
        await loadSocial()
    }
    func respondLink(_ link: LinkRec, accept: Bool) async {
        let body = try? JSONSerialization.data(withJSONObject: ["id": link.id, "accept": accept])
        _ = try? await request("/link/respond", method: "POST", body: body, auth: true)
        await loadSocial()
    }
    func shareReminder(_ link: LinkRec, _ r: Reminder) async {
        struct Payload: Encodable { var id: String; var reminder: Reminder }
        guard let body = try? JSONEncoder.lembre.encode(Payload(id: link.id, reminder: r)) else { return }
        _ = try? await request("/link/share", method: "POST", body: body, auth: true)
        showToast(prefs?.fmt("toastShared", r.title) ?? "[ * ] \(r.title)")
        await loadSocial()
    }
    func toggleShared(_ link: LinkRec, _ r: Reminder) async {
        let body = try? JSONSerialization.data(withJSONObject: ["id": link.id, "reminderId": r.id, "done": !r.done])
        _ = try? await request("/link/toggle", method: "POST", body: body, auth: true)
        prefs?.buzz(success: !r.done)
        await loadSocial()
    }
    func createInviteCode() async {
        guard loggedIn else { return }
        busy = true; defer { busy = false }
        do {
            let data = try await request("/link/invite-code", method: "POST", auth: true)
            let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            if let code = obj?["code"] as? String, let url = obj?["url"] as? String {
                inviteCode = code; inviteURL = url
                showToast(prefs?.t("toastInviteReady") ?? "[ * ]")
                prefs?.buzz(success: true)
            } else if let e = obj?["error"] as? String {
                showToast(prefs?.serverError(e) ?? e)
            }
        } catch { showToast(prefs?.t("errOffline") ?? "offline") }
    }
    static func extractInviteCode(_ raw: String) -> String {
        let up = raw.uppercased()
        if let r = up.range(of: "CODE=") {
            let tail = String(up[r.upperBound...])
            let code = tail.prefix { $0.isLetter || $0.isNumber || $0 == "-" }
            return String(code)
        }
        let cleaned = up.filter { $0.isLetter || $0.isNumber || $0 == "-" }
        return cleaned
    }
    func redeemInvite(_ raw: String) async {
        let code = Store.extractInviteCode(raw)
        guard !code.isEmpty else { return }
        guard loggedIn else {
            UserDefaults.standard.set(code, forKey: "lembre.pendingInvite")
            showToast(prefs?.t("needAccount") ?? "login")
            return
        }
        busy = true; defer { busy = false }
        do {
            let body = try JSONSerialization.data(withJSONObject: ["code": code])
            let data = try await request("/link/redeem", method: "POST", body: body, auth: true)
            let resp = try JSONDecoder.lembre.decode(LinkResponse.self, from: data)
            if resp.link != nil {
                showToast(prefs?.t("toastConnected") ?? "[ * ]")
                prefs?.buzz(success: true)
            } else if let e = resp.error {
                showToast(prefs?.serverError(e) ?? e)
            }
        } catch { showToast(prefs?.t("errOffline") ?? "offline") }
        await loadSocial()
    }
    /// Sign in with Apple: token vai pro backend verificar (JWKS Apple).
    /// Precisa entitlement com.apple.developer.applesignin no perfil
    /// que assina o IPA; sem isso o iOS recusa antes (erro honesto).
    func loginWithApple(idToken: String, fullName: String?) async {
        busy = true; status = "..."
        defer { busy = false }
        do {
            var obj: [String: Any] = ["identityToken": idToken, "deviceId": deviceId]
            if let fullName, !fullName.isEmpty { obj["fullName"] = fullName }
            let body = try JSONSerialization.data(withJSONObject: obj)
            let data = try await request("/auth/apple", method: "POST", body: body)
            let resp = try JSONDecoder().decode(AuthResponse.self, from: data)
            guard let tok = resp.token, let name = resp.username else {
                status = prefs?.serverError(resp.error) ?? "Apple ID"; return
            }
            await finishAuth(token: tok, name: name)
        } catch { status = prefs?.t("errOffline") ?? "offline" }
    }
    func revokeLink(_ link: LinkRec) async {
        let body = try? JSONSerialization.data(withJSONObject: ["id": link.id])
        _ = try? await request("/link", method: "DELETE", body: body, auth: true)
        await loadSocial()
    }

    // MARK: Notificacoes locais (+ banner em foreground + acoes)

    func setupNotifications() {
        let center = UNUserNotificationCenter.current()
        NotifDelegate.shared.store = self
        center.delegate = NotifDelegate.shared
        let done = UNNotificationAction(identifier: "LEMBRE_DONE",
                                        title: prefs?.t("doneBtn") ?? "[DONE]", options: [])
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

    private var notifGeneration = 0

    private func scheduleNotifications() {
        let center = UNUserNotificationCenter.current()
        notifGeneration += 1
        let generation = notifGeneration
        // P0: nada de removeAll. Diff com IDs estaveis "lembre-<id>":
        // so remove pendentes que nao sao mais desejadas (ou legado sem
        // prefixo); add com mesmo ID substitui a antiga. Se algo falhar
        // no meio, as outras notificacoes continuam existindo.
        let desired: [Reminder] = (prefs?.notifyDue == false) ? [] :
            reminders.filter { !$0.done && $0.date > Date().addingTimeInterval(-120) }
                .sorted { $0.date < $1.date }
                .prefix(60).map { $0 }  // teto iOS: 64 pendentes
        let desiredIDs = Set(desired.map { "lembre-\($0.id)" })
        let knownIDs = Set(reminders.map { $0.id })
        center.getPendingNotificationRequests { [weak self] pending in
            Task { @MainActor in
                guard let self, generation == self.notifGeneration else { return }
                let stale = pending.map { $0.identifier }.filter { id in
                    (id.hasPrefix("lembre-") && !desiredIDs.contains(id))
                        || knownIDs.contains(id)  // legado 3.2 sem prefixo
                }
                if !stale.isEmpty {
                    center.removePendingNotificationRequests(withIdentifiers: stale)
                }
                self.addNotifications(desired)
            }
        }
        if prefs?.notifyDue == false { updateBadge() }
    }

    private func addNotifications(_ desired: [Reminder]) {
        let center = UNUserNotificationCenter.current()
        for r in desired {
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
            center.add(UNNotificationRequest(identifier: "lembre-\(r.id)", content: content, trigger: trigger))
        }
    }

    private func notifyDoneNow(title: String) {
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = "[ Lembre ] ✓ \(prefs?.t("taskDone") ?? "done")"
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
            showToast(prefs?.t("toastLiveOff") ?? "Live Activity"); return
        }
        guard let state = liveState() else {
            showToast(prefs?.t("nothing") ?? "nothing scheduled."); return
        }
        Task {
            for a in Activity<LembreAttributes>.activities { await a.end(nil, dismissalPolicy: .immediate) }
            do {
                _ = try Activity.request(attributes: LembreAttributes(appName: "[ Lembre ]"),
                                         content: ActivityContent(state: state, staleDate: nil),
                                         pushType: nil)
                showToast("[ LIVE ] \(state.title) · \(state.time)")
            } catch {
                showToast(prefs?.t("toastLiveFail") ?? "Live Activity")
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
                    .foregroundStyle(i % 3 == 0 ? D.paper : accent)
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
            D.bg.ignoresSafeArea()
            if prefs.dust > 0 {
                Text(Dust.text)
                    .font(.scaled(10, design: .monospaced))
                    .foregroundStyle(D.paper.opacity(prefs.dust == 1 ? 0.05 : 0.11))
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
                    otaBanner
                    Group {
                        if tab == 3 {
                            SettingsView(store: store, prefs: prefs)
                        } else if tab == 2 {
                            MakeView(store: store, prefs: prefs) {
                                withAnimation(prefs.anim) { tab = 0 }
                            }
                        } else if tab == 1 {
                            if store.ota.socialEnabled {
                                SocialView(store: store, prefs: prefs)
                            } else {
                                Text(prefs.t("socialPaused"))
                                    .font(.scaled(14, design: .monospaced))
                                    .foregroundStyle(D.muted)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                            }
                        } else {
                            HomeView(store: store, prefs: prefs) {
                                withAnimation(prefs.anim) { tab = 2 }
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .safeAreaInset(edge: .bottom) {
                    homeBar.padding(.horizontal, 16).padding(.bottom, 10).padding(.top, 4)
                }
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
                            .foregroundStyle(D.paper).lineLimit(2)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .frame(maxWidth: 520)
                    .liquidGlass(.capsule, tint: prefs.accent.opacity(0.3), interactive: false)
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
        .dismissKeyboardOnTap()
        .onOpenURL { url in
            // lembre://join?code=XXXX (link do Memory Link)
            let code = Store.extractInviteCode(url.absoluteString)
            if !code.isEmpty {
                tab = 1
                Task { await store.redeemInvite(code) }
            }
        }
        .task {
            store.prefs = prefs
            await store.fetchOTA()
            if store.loggedIn { await store.pull(mergeLocal: true) }
        }
    }

    @ViewBuilder private var otaBanner: some View {
        if store.updateAvailable || !store.ota.announcement.isEmpty {
            Button {
                if store.updateAvailable, let u = URL(string: store.ota.ipaUrl) {
                    UIApplication.shared.open(u)
                }
            } label: {
                HStack(spacing: 8) {
                    Text("[ * ]").font(.scaled(12, weight: .bold, design: .monospaced))
                    Text(store.updateAvailable
                         ? prefs.fmt("newVersion", store.ota.latestVersion)
                         : store.ota.announcement)
                        .font(.scaled(12, design: .monospaced))
                        .lineLimit(2).multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(prefs.accent)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .liquidGlass(.rounded(16), tint: prefs.accent.opacity(0.2), interactive: false)
            }.buttonStyle(PressStyle(enabled: prefs.animations))
            .padding(.top, 8)
        }
    }

    private var header: some View {
        HStack {
            Button { withAnimation(prefs.anim) { tab = 0 }; prefs.buzz() } label: {
                Text("[LBR]")
                    .font(.scaled(20, weight: .medium, design: .monospaced))
                    .foregroundStyle(D.paper)
                    .padding(.horizontal, 16).frame(minHeight: 44)
                    .liquidGlass(.capsule)
            }.buttonStyle(PressStyle(enabled: prefs.animations))
            Spacer(minLength: 8)
            if !store.status.isEmpty {
                Text(store.status)
                    .font(.scaled(11, design: .monospaced))
                    .foregroundStyle(D.paper.opacity(0.5))
                    .lineLimit(1).truncationMode(.tail)
                    .layoutPriority(-1)
            }
            Button { withAnimation(prefs.anim) { tab = 3 }; prefs.buzz() } label: {
                ZStack(alignment: .bottomTrailing) {
                    AvatarView(prefs: prefs, size: 48)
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
            ForEach(Array(["[HOME]", "[SOCIAL]", "[MAKE]", "[STNGS]"].enumerated()), id: \.offset) { i, label in
                Button { withAnimation(prefs.anim) { tab = i }; prefs.buzz() } label: {
                    Text(label)
                        .font(.scaled(12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(tab == i ? D.paper : D.paper.opacity(0.45))
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity).frame(minHeight: 48)
                        .liquidGlass(.capsule, tint: tab == i ? prefs.accent.opacity(0.4) : nil)
                }.buttonStyle(PressStyle(enabled: prefs.animations))
            }
        }
        .padding(6)
        .liquidGlass(.capsule, interactive: false)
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
                    .foregroundStyle(D.paper)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .offset(y: appeared ? 0 : 14).opacity(appeared ? 1 : 0)
                Text(store.ota.tagline.isEmpty ? prefs.t("tagline") : store.ota.tagline)
                    .font(.scaled(13, design: .monospaced))
                    .foregroundStyle(D.muted)
                    .multilineTextAlignment(.center)
                    .offset(y: appeared ? 0 : 14).opacity(appeared ? 1 : 0)

                if !store.ota.announcement.isEmpty {
                    Text(store.ota.announcement)
                        .font(.scaled(12, design: .monospaced))
                        .foregroundStyle(prefs.accent)
                        .multilineTextAlignment(.center)
                }
                VStack(spacing: 12) {
                    TextField(register ? prefs.t("user") : prefs.t("emailOrUser"), text: $email)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.asciiCapable)
                        .textContentType(.username)
                        .font(.scaled(16, design: .monospaced))
                        .foregroundStyle(D.paper)
                        .padding(.horizontal, 18).frame(minHeight: 54)
                        .liquidGlass(.rounded(19), interactive: false)
                    SecureField(prefs.t("pass"), text: $password)
                        .textContentType(register ? .newPassword : .password)
                        .font(.scaled(16, design: .monospaced))
                        .foregroundStyle(D.paper)
                        .padding(.horizontal, 18).frame(minHeight: 54)
                        .liquidGlass(.rounded(19), interactive: false)
                }
                .padding(.top, 8)
                .offset(y: appeared ? 0 : 18).opacity(appeared ? 1 : 0)

                Button {
                    Task {
                        if register {
                            await store.register(username: email, password: password)
                        } else {
                            await store.login(identifier: email, password: password)
                        }
                    }
                } label: {
                    Text(store.busy ? "[ ... ]"
                         : (register ? prefs.t("create") : prefs.t("enter")))
                        .font(.scaled(15, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity).frame(minHeight: 54)
                        .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
                }.buttonStyle(PressStyle(enabled: prefs.animations)).disabled(store.busy)

                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.fullName]
                } onCompletion: { result in
                    switch result {
                    case .success(let auth):
                        if let cred = auth.credential as? ASAuthorizationAppleIDCredential,
                           let data = cred.identityToken,
                           let token = String(data: data, encoding: .utf8) {
                            let name = [cred.fullName?.givenName, cred.fullName?.familyName]
                                .compactMap { $0 }.joined(separator: " ")
                            Task { await store.loginWithApple(idToken: token, fullName: name) }
                        } else {
                            store.status = prefs.t("appleNote")
                        }
                    case .failure:
                        // Sem entitlement no perfil que assinou = iOS recusa.
                        store.status = prefs.t("appleNote")
                    }
                }
                .signInWithAppleButtonStyle(.white)
                .frame(maxWidth: .infinity).frame(height: 50)
                .clipShape(Capsule())
                Text(prefs.t("appleNote"))
                    .font(.scaled(10, design: .monospaced))
                    .foregroundStyle(D.paper.opacity(0.4))
                    .multilineTextAlignment(.center)

                Button {
                    withAnimation(prefs.anim) { register.toggle(); store.awaitingCode = false }
                    prefs.buzz()
                } label: {
                    Text(register ? prefs.t("haveAccount") : prefs.t("firstTime"))
                        .font(.scaled(13, design: .monospaced))
                        .foregroundStyle(D.paper.opacity(0.7))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, 16).frame(minHeight: 40)
                        .liquidGlass(.capsule)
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
                        .foregroundStyle(D.paper.opacity(0.45))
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
        .softEdges()
        .scrollDismissesKeyboard(.interactively)
        .animation(prefs.animations ? .snappy(duration: 0.55) : nil, value: appeared)
        .animation(prefs.anim, value: store.awaitingCode)
        .onAppear { appeared = true }
    }

    private var langRow: some View {
        HStack(spacing: 6) {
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
                .font(.scaled(12, weight: .bold, design: .monospaced))
                .foregroundStyle(selected ? .black : D.paper.opacity(0.6))
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity).frame(minHeight: 34)
                .liquidGlass(.capsule, tint: selected ? prefs.accent.opacity(0.9) : nil)
        }.buttonStyle(PressStyle(enabled: prefs.animations))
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
            VStack(alignment: .leading, spacing: 14) {
                greeting.padding(.top, 16)
                digitalClock
                memorySignal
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
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 2)
            .padding(.bottom, 84)
        }
        .softEdges()
        .scrollDismissesKeyboard(.interactively)
    }

    private var greeting: some View {
        let hour = Calendar.current.component(.hour, from: Date())
        let key = hour < 5 ? "evening" : (hour < 12 ? "morning" : (hour < 18 ? "afternoon" : "evening"))
        let name = prefs.displayName.trimmingCharacters(in: .whitespaces)
        return VStack(alignment: .leading, spacing: 2) {
            Text(name.isEmpty ? "\(prefs.t(key)) *" : "\(prefs.t(key)), \(name) *")
                .font(.scaled(15, weight: .medium, design: .monospaced))
                .foregroundStyle(D.muted)
                .multilineTextAlignment(.leading).lineLimit(2)
            if !prefs.bio.trimmingCharacters(in: .whitespaces).isEmpty {
                Text(prefs.bio)
                    .font(.scaled(11, design: .monospaced))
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
                    Capsule().fill(D.paper.opacity(0.10))
                    Capsule().fill(prefs.accent)
                        .frame(width: max(geo.size.width * frac, store.doneCount > 0 ? 14 : 0))
                }
            }
            .frame(height: 8)
            .animation(prefs.anim, value: frac)
            Text(store.pendingCount == 0 && store.doneCount > 0
                 ? prefs.t("allDone")
                 : "\(store.doneCount)/\(store.reminders.count) \(prefs.t("taskDone")) · \(store.pendingCount) \(prefs.t("remaining"))")
                .font(.scaled(11, design: .monospaced))
                .foregroundStyle(D.paper.opacity(0.5))
        }
        .padding(.horizontal, 4)
    }

    private var digitalClock: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let c = Calendar.current.dateComponents([.hour, .minute, .second, .weekday, .day, .month], from: context.date)
            let h24 = c.hour ?? 0
            let hShown = prefs.hour24 ? h24 : ((h24 + 11) % 12) + 1
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(String(format: "%02d:%02d", hShown, c.minute ?? 0))
                        .font(.scaled(68, weight: .light, design: .rounded))
                        .foregroundStyle(D.paper)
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
                            .foregroundStyle(D.paper.opacity(0.55))
                    }
                }
                .animation(prefs.animations ? .snappy(duration: 0.3) : nil, value: c.second)
                Text(dayLabel(weekday: c.weekday ?? 1, day: c.day ?? 1, month: c.month ?? 1))
                    .font(.scaled(12, design: .monospaced))
                    .tracking(1.4)
                    .foregroundStyle(D.muted)
            }
        }
    }

    // Memory Signal [ * ] — assinatura discreta 4.0: 5 ticks do dia,
    // lime = parte do dia ja vivida; ponto = proximo lembrete existe.
    private var memorySignal: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let cal = Calendar.current
            let mins = Double(cal.component(.hour, from: context.date) * 60
                              + cal.component(.minute, from: context.date))
            let lit = Int((mins / 1440.0 * 5).rounded())
            HStack(spacing: 8) {
                Text("[ * ] MEMORY SIGNAL")
                    .font(.scaled(10, weight: .semibold, design: .monospaced))
                    .tracking(1.6).foregroundStyle(D.muted)
                HStack(spacing: 3) {
                    ForEach(0..<5, id: \.self) { i in
                        Capsule()
                            .fill(i < lit ? prefs.accent : D.elevated)
                            .frame(width: 14, height: 3)
                    }
                }
                if store.next != nil {
                    Circle().fill(prefs.accent).frame(width: 5, height: 5)
                }
                Spacer()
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
                .foregroundStyle(D.paper)
                .frame(width: 58, height: 58)
                .liquidGlass(.rounded(19), tint: palette[r.color % palette.count].opacity(0.4))
            VStack(alignment: .leading, spacing: 3) {
                Text(prefs.t("next")).font(.scaled(10, weight: .semibold, design: .monospaced))
                    .tracking(1.6).foregroundStyle(prefs.accent)
                Text(r.title).font(.scaled(17, weight: .medium)).foregroundStyle(D.paper)
                    .lineLimit(2).minimumScaleFactor(0.8)
                Text(r.note.isEmpty ? timeLabel(r.date) : "\(timeLabel(r.date)) · \(r.note)")
                    .font(.scaled(13)).foregroundStyle(D.paper.opacity(0.55)).lineLimit(1)
            }
            Spacer(minLength: 4)
            Text(shortTime(r.date))
                .font(.scaled(20, weight: .light, design: .rounded))
                .foregroundStyle(D.paper)
        }
        .padding(16)
        .liquidGlass(.rounded(26), interactive: false)
    }

    private var emptyCard: some View {
        Button { goMake() } label: {
            VStack(spacing: 6) {
                Text(prefs.t("nothing")).font(.scaled(17, weight: .medium)).foregroundStyle(D.paper)
                Text(prefs.t("createFirst")).font(.scaled(12, design: .monospaced)).foregroundStyle(prefs.accent)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 26)
            .liquidGlass(.rounded(26))
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }

    private func row(_ r: Reminder) -> some View {
        HStack(spacing: 12) {
            Button { withAnimation(prefs.anim) { store.toggle(r) } } label: {
                Image(systemName: r.done ? "checkmark.circle.fill" : "circle")
                    .font(.scaled(20, weight: .light))
                    .foregroundStyle(r.done ? prefs.accent : D.paper.opacity(0.6))
                    .symbolEffect(.bounce, value: r.done)
                    .frame(width: 40, height: 40)
                    .liquidGlass(.circle, tint: r.done ? prefs.accent.opacity(0.35) : nil)
            }.buttonStyle(PressStyle(enabled: prefs.animations))
            RoundedRectangle(cornerRadius: 2)
                .fill(palette[r.color % palette.count]).frame(width: 3, height: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(r.title).font(.scaled(16))
                    .foregroundStyle(D.paper.opacity(r.done ? 0.4 : 0.92))
                    .strikethrough(r.done, color: prefs.accent)
                    .lineLimit(1).truncationMode(.tail)
                Text(r.note.isEmpty ? timeLabel(r.date) : "\(timeLabel(r.date)) · \(r.note)")
                    .font(.scaled(12)).foregroundStyle(D.paper.opacity(0.45)).lineLimit(1)
            }
            Spacer(minLength: 2)
            Image(systemName: r.icon)
                .font(.scaled(13, weight: .light))
                .foregroundStyle(D.paper.opacity(0.4))
            Text(shortTime(r.date)).font(.scaled(15, design: .monospaced))
                .foregroundStyle(D.paper.opacity(0.55))
                .lineLimit(1).fixedSize(horizontal: true, vertical: false)
            Button { withAnimation(prefs.anim) { store.delete(r) } } label: {
                Text("[x]").font(.scaled(12, design: .monospaced))
                    .foregroundStyle(D.paper.opacity(0.5))
                    .frame(width: 38, height: 38)
                    .liquidGlass(.circle)
            }.buttonStyle(PressStyle(enabled: prefs.animations))
        }
        .padding(.horizontal, 2).padding(.vertical, 6).frame(minHeight: 60)
        .overlay(alignment: .bottom) {
            Rectangle().fill(D.paper.opacity(0.08)).frame(height: 1)
        }
    }

    private func glassButton(_ label: String, tint: Color?, dark: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).font(.scaled(14, weight: .bold, design: .monospaced))
                .foregroundStyle(dark ? .black : D.paper)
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
                Text("[MAKE]").font(.scaled(22, weight: .medium, design: .monospaced))
                    .foregroundStyle(D.paper).padding(.top, 18)
                sectionLabel("01 / \(prefs.t("what"))")
                TextField(prefs.t("what"), text: $title)
                    .font(.scaled(26, weight: .semibold)).foregroundStyle(D.paper)
                    .padding(.horizontal, 18).frame(minHeight: 76)
                    .liquidGlass(.rounded(19), interactive: false)
                sectionLabel("02 / \(prefs.t("note"))")
                TextField(prefs.t("note"), text: $note)
                    .font(.scaled(15)).foregroundStyle(D.paper.opacity(0.9))
                    .padding(.horizontal, 18).frame(minHeight: 48)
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
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .liquidGlass(.rounded(22), interactive: false)

                sectionLabel("03 / \(prefs.t("icon")) · \(prefs.t("color"))")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                    ForEach(reminderIcons, id: \.self) { name in
                        Button {
                            withAnimation(prefs.anim) { icon = name }
                            prefs.buzz()
                        } label: {
                            Image(systemName: name)
                                .font(.scaled(17, weight: .light))
                                .foregroundStyle(icon == name ? .black : D.paper.opacity(0.75))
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
                                .overlay(Circle().strokeBorder(D.paper, lineWidth: color == i ? 2 : 0))
                                .scaleEffect(color == i && prefs.animations ? 1.12 : 1)
                                .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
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
                        .font(.scaled(15, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black)
                        .lineLimit(1).minimumScaleFactor(0.55)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity).frame(minHeight: 54)
                        .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
                }.buttonStyle(PressStyle(enabled: prefs.animations))
                .opacity(title.trimmingCharacters(in: .whitespaces).isEmpty ? 0.45 : 1)
                .animation(prefs.anim, value: title.isEmpty)

                Text(store.loggedIn ? prefs.t("saveCloud") : prefs.t("saveLocal"))
                    .font(.scaled(11, design: .monospaced))
                    .foregroundStyle(D.paper.opacity(0.45))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 2)
            .padding(.bottom, 96)
        }
        .softEdges()
        .scrollDismissesKeyboard(.interactively)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.scaled(10, weight: .semibold, design: .monospaced))
            .tracking(1.6).foregroundStyle(prefs.accent)
    }

    private func quickChip(_ label: String, action: @escaping () -> Void) -> some View {
        Button { withAnimation(prefs.anim) { action() }; prefs.buzz() } label: {
            Text(label)
                .font(.scaled(12, weight: .semibold, design: .monospaced))
                .foregroundStyle(D.paper.opacity(0.85))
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
    // device slots carregam no appear
    @State private var deletePassword = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text("[STNGS]").font(.scaled(22, weight: .medium, design: .monospaced))
                    .foregroundStyle(D.paper).padding(.top, 18)

                profileCard
                languageCard
                notifCard
                appearanceCard
                behaviorCard
                accountCard

                if !store.status.isEmpty {
                    Text(store.status).font(.scaled(12, design: .monospaced))
                        .foregroundStyle(prefs.accent)
                }

                Text("[LBR] LEMBRE · 4.2\n" + prefs.t("madeToRemember") + " " + store.otaStatus)
                    .font(.scaled(11, design: .monospaced))
                    .foregroundStyle(D.paper.opacity(0.35))
                    .padding(.top, 10)
                Color.clear.frame(height: 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 2)
            .padding(.bottom, 84)
        }
        .softEdges()
        .scrollDismissesKeyboard(.interactively)
    }

    // Perfil personalizavel
    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(prefs.t("profile"))
            HStack(spacing: 14) {
                AvatarView(prefs: prefs, size: 72)
                VStack(alignment: .leading, spacing: 2) {
                    Text(prefs.displayName.isEmpty
                         ? (store.username ?? prefs.t("noAccount"))
                         : prefs.displayName)
                        .font(.scaled(18, weight: .semibold)).foregroundStyle(D.paper)
                    Text(store.username ?? prefs.t("noAccount"))
                        .font(.scaled(12, design: .monospaced))
                        .foregroundStyle(D.paper.opacity(0.5))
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
                .font(.scaled(15)).foregroundStyle(D.paper)
                .padding(.horizontal, 16).frame(minHeight: 48)
                .liquidGlass(.rounded(17), interactive: false)
            TextField(prefs.t("bio"), text: $prefs.bio)
                .onSubmit { store.pushProfile() }
                .font(.scaled(14)).foregroundStyle(D.paper.opacity(0.9))
                .padding(.horizontal, 16).frame(minHeight: 44)
                .liquidGlass(.rounded(17), interactive: false)

            HStack(spacing: 8) {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Text(prefs.t("photo"))
                        .font(.scaled(13, weight: .bold, design: .monospaced))
                        .foregroundStyle(D.paper)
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
                            .foregroundStyle(D.paper.opacity(0.65))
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
                .tracking(1.4).foregroundStyle(D.paper.opacity(0.5))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                ForEach(avatarSymbols, id: \.self) { name in
                    Button {
                        withAnimation(prefs.anim) { prefs.avatar = name; prefs.photoData = nil }
                        store.pushProfile()
                        prefs.buzz()
                    } label: {
                        Image(systemName: name)
                            .font(.scaled(18, weight: .light))
                            .foregroundStyle(prefs.avatar == name ? .black : D.paper.opacity(0.75))
                            .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                            .liquidGlass(.circle, tint: prefs.avatar == name ? prefs.accent.opacity(0.9) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }

            Text(prefs.t("accent").uppercased())
                .font(.scaled(10, weight: .semibold, design: .monospaced))
                .tracking(1.4).foregroundStyle(D.paper.opacity(0.5))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                ForEach(palette.indices, id: \.self) { i in
                    Button {
                        withAnimation(prefs.anim) { prefs.accentIdx = i }
                        store.pushProfile()
                        prefs.buzz()
                    } label: {
                        Circle().fill(palette[i]).frame(width: 24, height: 24)
                            .overlay(Circle().strokeBorder(D.paper, lineWidth: prefs.accentIdx == i ? 2 : 0))
                            .scaleEffect(prefs.accentIdx == i && prefs.animations ? 1.15 : 1)
                            .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                            .liquidGlass(.circle, tint: prefs.accentIdx == i ? palette[i].opacity(0.45) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
            Text(prefs.t("profileLocal"))
                .font(.scaled(10, design: .monospaced))
                .foregroundStyle(D.paper.opacity(0.35))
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
                .foregroundStyle(D.paper.opacity(0.45))
        }
        .card(prefs)
    }
    private func langButton(label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(prefs.anim) { action() }
            prefs.buzz()
        } label: {
            Text(label)
                .font(.scaled(13, weight: .bold, design: .monospaced))
                .foregroundStyle(selected ? .black : D.paper.opacity(0.65))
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
                Text(prefs.t("dust")).font(.scaled(14)).foregroundStyle(D.paper.opacity(0.9)).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 8)
                ForEach(Array([prefs.t("off"), prefs.t("low"), prefs.t("high")].enumerated()), id: \.offset) { i, label in
                    Button {
                        withAnimation(prefs.anim) { prefs.dust = i }
                        prefs.buzz()
                    } label: {
                        Text(label)
                            .font(.scaled(11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(prefs.dust == i ? .black : D.paper.opacity(0.65))
                            .padding(.horizontal, 12).frame(minHeight: 34)
                            .liquidGlass(.capsule, tint: prefs.dust == i ? prefs.accent.opacity(0.9) : nil)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
            .padding(.horizontal, 14).frame(minHeight: 52)
            .liquidGlass(.rounded(17), interactive: false)
        }
        .card(prefs)
    }

    private var behaviorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(prefs.t("behavior"))
            HStack {
                Text(prefs.t("snoozeMin")).font(.scaled(14)).foregroundStyle(D.paper.opacity(0.9)).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 8)
                ForEach([5, 9, 15, 30], id: \.self) { mins in
                    Button {
                        withAnimation(prefs.anim) { prefs.snoozeMin = mins }
                        prefs.buzz()
                        store.setupNotifications()
                    } label: {
                        Text("\(mins)")
                            .font(.scaled(12, weight: .bold, design: .monospaced))
                            .foregroundStyle(prefs.snoozeMin == mins ? .black : D.paper.opacity(0.65))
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
        .card(prefs)
    }

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(prefs.t("account"))
            Text(store.username ?? prefs.t("noAccount"))
                .font(.scaled(17, weight: .medium)).foregroundStyle(D.paper)
                .lineLimit(1).truncationMode(.middle)
            Text(store.loggedIn ? prefs.t("cloudData") : prefs.t("localData"))
                .font(.scaled(12)).foregroundStyle(D.paper.opacity(0.5))
            settingButton(prefs.t("updateOta") + " " + store.otaStatus, tint: nil, dark: false) {
                Task { await store.fetchOTA(); store.showToast(store.otaStatus) }
            }
            if store.loggedIn {
                Text("DEVICE IDENTITY · \(store.deviceSlots)/2 " + prefs.t("deviceIdentity") +
                     (store.deviceCooldown > Date().timeIntervalSince1970 * 1000
                      ? " · " + prefs.t("replaceAfter") : ""))
                    .font(.scaled(11, design: .monospaced)).foregroundStyle(D.paper.opacity(0.55))
                settingButton(prefs.t("replaceAccount"), tint: nil, dark: false) {
                    Task { await store.replaceIntent() }
                }
                settingButton(prefs.t("syncNow"), tint: prefs.accent.opacity(0.85), dark: true) {
                    Task { await store.syncNow() }
                }
                settingButton(prefs.t("logout"), tint: nil, dark: false) { store.logout() }
                if confirmingDelete {
                    Text(prefs.t("deleteWarn"))
                        .font(.scaled(12)).foregroundStyle(.red.opacity(0.9))
                    SecureField(prefs.t("pass"), text: $deletePassword)
                        .font(.scaled(15, design: .monospaced)).foregroundStyle(D.paper)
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

    private func sectionTitle(_ text: String) -> some View {
        Text(text).font(.scaled(10, weight: .semibold, design: .monospaced))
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
                Text(label).font(.scaled(14)).foregroundStyle(D.paper.opacity(0.9))
                    .lineLimit(2).minimumScaleFactor(0.75)
                Spacer(minLength: 8)
                Text(isOn.wrappedValue ? "[x]" : "[ ]")
                    .font(.scaled(14, weight: .bold, design: .monospaced))
                    .foregroundStyle(isOn.wrappedValue ? .black : D.paper.opacity(0.55))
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
                .foregroundStyle(dark ? .black : D.paper)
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

// MARK: Social — Memory Link + chat global (4.0, sobre 3.2-fixed)

struct SocialView: View {
    @ObservedObject var store: Store
    @ObservedObject var prefs: Prefs
    @State private var inviteTo = ""
    @State private var draft = ""
    @State private var shareTarget: LinkRec?
    @State private var redeemCode = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text("[SOCIAL]").font(.scaled(22, weight: .medium, design: .monospaced))
                    .foregroundStyle(D.paper).padding(.top, 18)
                Text("MEMORY LINK · CHAT GLOBAL")
                    .font(.scaled(10, weight: .semibold, design: .monospaced))
                    .tracking(1.6).foregroundStyle(prefs.accent)
                if !store.loggedIn {
                    Text(prefs.t("needAccount"))
                        .font(.scaled(14)).foregroundStyle(D.paper.opacity(0.8))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16).liquidGlass(.rounded(22), interactive: false)
                } else {
                    linkCard
                    chatCard
                }
                Color.clear.frame(height: 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 2)
            .padding(.bottom, 84)
        }
        .softEdges()
        .scrollDismissesKeyboard(.interactively)
        .task {
            await store.loadSocial()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                if store.loggedIn { await store.loadSocial() }
            }
        }
        .sheet(item: $shareTarget) { link in
            VStack(alignment: .leading, spacing: 12) {
                Text(prefs.fmt("shareWith", link.otherName))
                    .font(.scaled(16, weight: .semibold, design: .monospaced))
                    .foregroundStyle(D.paper)
                if store.reminders.isEmpty {
                    Text(prefs.t("nothing")).foregroundStyle(D.muted)
                }
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(store.reminders) { r in
                            Button {
                                Task { await store.shareReminder(link, r); shareTarget = nil }
                            } label: {
                                HStack {
                                    Image(systemName: r.icon).foregroundStyle(prefs.accent)
                                    Text(r.title).foregroundStyle(D.paper).lineLimit(1)
                                    Spacer()
                                    Text("[ + ]").font(.scaled(12, design: .monospaced))
                                        .foregroundStyle(prefs.accent)
                                }
                                .padding(14).liquidGlass(.rounded(17), interactive: false)
                            }.buttonStyle(PressStyle(enabled: prefs.animations))
                        }
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(D.bg)
            .preferredColorScheme(.dark)
        }
    }

    private var linkCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("MEMORY LINK").font(.scaled(10, weight: .semibold, design: .monospaced))
                .tracking(1.6).foregroundStyle(prefs.accent)
            inviteLinkBox
            redeemBox
            HStack(spacing: 8) {
                TextField(prefs.t("inviteUser"), text: $inviteTo)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .font(.scaled(14, design: .monospaced)).foregroundStyle(D.paper)
                    .padding(.horizontal, 14).frame(minHeight: 48)
                    .liquidGlass(.rounded(17), interactive: false)
                Button {
                    Task { await store.inviteLink(inviteTo); inviteTo = "" }
                } label: {
                    Text(prefs.t("invite")).font(.scaled(12, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black).lineLimit(1).minimumScaleFactor(0.6)
                        .padding(.horizontal, 12).frame(minHeight: 48)
                        .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
                }.buttonStyle(PressStyle(enabled: prefs.animations))
            }
            if store.links.isEmpty {
                Text(prefs.t("noLink"))
                    .font(.scaled(12)).foregroundStyle(D.muted)
            }
            ForEach(store.links) { link in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(link.otherName).font(.scaled(15, weight: .semibold))
                                .foregroundStyle(D.paper)
                            Text("\(link.other) · \(prefs.t(link.status))")
                                .font(.scaled(11, design: .monospaced)).foregroundStyle(D.muted)
                        }
                        Spacer()
                        if link.status == "pending" && link.direction == "received" {
                            smallBtn(prefs.t("accept"), accent: true) {
                                Task { await store.respondLink(link, accept: true) }
                            }
                            smallBtn("[ x ]", accent: false) {
                                Task { await store.respondLink(link, accept: false) }
                            }
                        } else if link.status == "accepted" {
                            smallBtn(prefs.t("addReminder"), accent: true) { shareTarget = link }
                            smallBtn(prefs.t("revoke"), accent: false) {
                                Task { await store.revokeLink(link) }
                            }
                        }
                    }
                    ForEach(link.shared) { r in
                        HStack(spacing: 10) {
                            Button { Task { await store.toggleShared(link, r) } } label: {
                                Image(systemName: r.done ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(r.done ? prefs.accent : D.muted)
                                    .frame(width: 36, height: 36).liquidGlass(.circle)
                            }.buttonStyle(PressStyle(enabled: prefs.animations))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(r.title).font(.scaled(14))
                                    .foregroundStyle(D.paper.opacity(r.done ? 0.4 : 0.92))
                                    .strikethrough(r.done, color: prefs.accent).lineLimit(1)
                                Text(sharedTime(r.date)).font(.scaled(11, design: .monospaced))
                                    .foregroundStyle(D.muted)
                            }
                            Spacer()
                        }
                    }
                }
                .padding(12).liquidGlass(.rounded(17), interactive: false)
            }
        }
        .card(prefs)
    }

    private var inviteLinkBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(prefs.t("myInvite")).font(.scaled(10, weight: .semibold, design: .monospaced))
                .tracking(1.4).foregroundStyle(D.muted)
            Text(prefs.t("inviteHint")).font(.scaled(11)).foregroundStyle(D.muted)
            if store.inviteURL.isEmpty {
                Button { Task { await store.createInviteCode() } } label: {
                    Text(prefs.t("createInvite")).font(.scaled(12, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black).frame(maxWidth: .infinity).frame(minHeight: 44)
                        .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
                }.buttonStyle(PressStyle(enabled: prefs.animations))
            } else {
                Text(store.inviteCode)
                    .font(.scaled(20, weight: .bold, design: .monospaced))
                    .foregroundStyle(prefs.accent).textSelection(.enabled)
                Text(store.inviteURL)
                    .font(.scaled(11, design: .monospaced)).foregroundStyle(D.paper.opacity(0.7))
                    .lineLimit(2).textSelection(.enabled)
                HStack(spacing: 8) {
                    Button {
                        UIPasteboard.general.string = store.inviteURL
                        store.showToast(prefs.t("copied")); prefs.buzz(success: true)
                    } label: {
                        Text(prefs.t("copy")).font(.scaled(12, weight: .bold, design: .monospaced))
                            .foregroundStyle(D.paper).frame(maxWidth: .infinity).frame(minHeight: 42)
                            .liquidGlass(.capsule)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                    ShareLink(item: prefs.fmt("inviteShareText", store.inviteURL)) {
                        Text(prefs.t("share")).font(.scaled(12, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black).frame(maxWidth: .infinity).frame(minHeight: 42)
                            .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
                    }
                    Button { Task { await store.createInviteCode() } } label: {
                        Text(prefs.t("refresh")).font(.scaled(11, weight: .bold, design: .monospaced))
                            .foregroundStyle(D.paper.opacity(0.75)).padding(.horizontal, 10).frame(minHeight: 42)
                            .liquidGlass(.capsule)
                    }.buttonStyle(PressStyle(enabled: prefs.animations))
                }
            }
        }
        .padding(12).liquidGlass(.rounded(17), interactive: false)
    }
    private var redeemBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(prefs.t("haveCode")).font(.scaled(10, weight: .semibold, design: .monospaced))
                .tracking(1.4).foregroundStyle(D.muted)
            HStack(spacing: 8) {
                TextField(prefs.t("pasteCode"), text: $redeemCode)
                    .textInputAutocapitalization(.characters).autocorrectionDisabled()
                    .font(.scaled(13, design: .monospaced)).foregroundStyle(D.paper)
                    .padding(.horizontal, 14).frame(minHeight: 48)
                    .liquidGlass(.rounded(17), interactive: false)
                Button {
                    let c = redeemCode; redeemCode = ""
                    Task { await store.redeemInvite(c) }
                } label: {
                    Text(prefs.t("join")).font(.scaled(12, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black).lineLimit(1).minimumScaleFactor(0.6)
                        .padding(.horizontal, 12).frame(minHeight: 48)
                        .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
                }.buttonStyle(PressStyle(enabled: prefs.animations))
            }
        }
        .padding(12).liquidGlass(.rounded(17), interactive: false)
    }
    private var chatCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(prefs.t("globalChat")).font(.scaled(10, weight: .semibold, design: .monospaced))
                    .tracking(1.6).foregroundStyle(prefs.accent)
                Spacer()
                smallBtn(prefs.t("refresh"), accent: false) { Task { await store.loadSocial() } }
            }
            Text(prefs.t("chatNote"))
                .font(.scaled(11)).foregroundStyle(D.muted)
            if store.chat.isEmpty {
                Text(prefs.t("noMessages"))
                    .font(.scaled(13)).foregroundStyle(D.muted)
            }
            ForEach(store.chat) { m in
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(m.mine == true ? prefs.t("you") : m.author)
                            .font(.scaled(11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(m.mine == true ? prefs.accent : D.paper.opacity(0.75))
                        Text(chatTime(m.at)).font(.scaled(10, design: .monospaced))
                            .foregroundStyle(D.muted)
                        Spacer()
                        if m.mine != true {
                            smallBtn("[ ! ]", accent: false) { Task { await store.reportChat(m) } }
                            smallBtn(prefs.t("block"), accent: false) { Task { await store.blockChat(m) } }
                        }
                    }
                    Text(m.text).font(.scaled(14)).foregroundStyle(D.paper.opacity(0.92))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(10).liquidGlass(.rounded(14), interactive: false)
            }
            HStack(spacing: 8) {
                TextField(prefs.t("message"), text: $draft, axis: .vertical)
                    .lineLimit(1...3)
                    .font(.scaled(14)).foregroundStyle(D.paper)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .liquidGlass(.rounded(17), interactive: false)
                Button {
                    let t = draft; draft = ""
                    Task { await store.sendChat(t) }
                } label: {
                    Text(prefs.t("send")).font(.scaled(12, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black).lineLimit(1)
                        .padding(.horizontal, 12).frame(minHeight: 48)
                        .liquidGlass(.capsule, tint: prefs.accent.opacity(0.9))
                }.buttonStyle(PressStyle(enabled: prefs.animations))
                .opacity(draft.trimmingCharacters(in: .whitespaces).isEmpty ? 0.45 : 1)
            }
        }
        .card(prefs)
    }

    private func smallBtn(_ label: String, accent: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).font(.scaled(11, weight: .bold, design: .monospaced))
                .foregroundStyle(accent ? .black : D.paper.opacity(0.75))
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, 10).frame(minHeight: 36)
                .liquidGlass(.capsule, tint: accent ? prefs.accent.opacity(0.9) : nil)
        }.buttonStyle(PressStyle(enabled: prefs.animations))
    }
    private func sharedTime(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.day, .month, .hour, .minute], from: d)
        return String(format: "%02d/%02d %02d:%02d", c.day ?? 1, c.month ?? 1, c.hour ?? 0, c.minute ?? 0)
    }
    private func chatTime(_ ms: Double) -> String {
        let d = Date(timeIntervalSince1970: ms / 1000)
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
}

#Preview { ContentView() }

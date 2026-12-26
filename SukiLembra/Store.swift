import Foundation
import UserNotifications
import Combine

@MainActor
final class Store: ObservableObject {
    @Published var reminders: [Reminder] = [] { didSet { save(); rescheduleAll() } }
    @Published var syncStatus: String = "[ sync: -- ]"
    @Published var ringing: Reminder? = nil

    // Natsuki edita este arquivo no GitHub; o app baixa e mescla.
    var syncURLString: String {
        get { UserDefaults.standard.string(forKey: "syncURL")
              ?? "https://raw.githubusercontent.com/Kyoto-Designs/Suki-lembra/main/reminders.json" }
        set { UserDefaults.standard.set(newValue, forKey: "syncURL") }
    }

    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("reminders.json")
    }

    init() {
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder.iso.decode([Reminder].self, from: data) {
            reminders = decoded
        } else {
            reminders = [
                Reminder(title: "acordar pra escola", date: Date().addingTimeInterval(3600),
                         repeatRule: .weekdays, colorHex: "#C6FF4D"),
                Reminder(title: "postar Oddlet", note: "dom / qua / sex",
                         date: Date().addingTimeInterval(7200), colorHex: "#FF6FAE")
            ]
        }
    }

    private func save() {
        if let data = try? JSONEncoder.iso.encode(reminders) {
            try? data.write(to: fileURL)
        }
    }

    func add(_ r: Reminder) { reminders.append(r); sort() }
    func update(_ r: Reminder) {
        var r = r; r.updatedAt = Date()
        if let i = reminders.firstIndex(where: { $0.id == r.id }) { reminders[i] = r }
        sort()
    }
    func delete(_ r: Reminder) { reminders.removeAll { $0.id == r.id } }
    func toggleDone(_ r: Reminder) {
        var r = r; r.done.toggle(); update(r)
    }
    private func sort() { reminders.sort { $0.date < $1.date } }

    func snooze(_ r: Reminder) {
        var r = r
        r.date = Date().addingTimeInterval(Double(r.snoozeMinutes) * 60)
        r.done = false
        ringing = nil
        update(r)
    }

    // MARK: - GitHub sync (leitura; Natsuki edita reminders.json no repo)
    func sync() async {
        guard let url = URL(string: syncURLString) else {
            syncStatus = "[ sync: url invalida ]"; return
        }
        syncStatus = "[ sync: baixando... ]"
        do {
            var req = URLRequest(url: url)
            req.cachePolicy = .reloadIgnoringLocalCacheData
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
                syncStatus = "[ sync: nao achei o arquivo ]"; return
            }
            let remote = try JSONDecoder.iso.decode(SyncFile.self, from: data).reminders
            var merged = reminders
            for r in remote {
                if let i = merged.firstIndex(where: { $0.id == r.id }) {
                    if r.updatedAt > merged[i].updatedAt { merged[i] = r }
                } else { merged.append(r) }
            }
            reminders = merged.sorted { $0.date < $1.date }
            syncStatus = "[ sync: ok \(remote.count) do github ]"
        } catch {
            syncStatus = "[ sync: falhou ]"
        }
    }

    // MARK: - Notificacoes / alarme
    func requestPermission() {
        let center = UNUserNotificationCenter.current()
        let snooze = UNNotificationAction(identifier: "SNOOZE", title: "[snooze]", options: [])
        let done = UNNotificationAction(identifier: "DONE", title: "[feito]", options: [.destructive])
        let cat = UNNotificationCategory(identifier: "ALARM", actions: [snooze, done],
                                         intentIdentifiers: [], options: [])
        center.setNotificationCategories([cat])
        center.requestAuthorization(options: [.alert, .sound, .badge, .timeSensitive]) { _, _ in }
    }

    private func rescheduleAll() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for r in reminders where !r.done {
            schedule(r, center: center)
        }
    }

    private func schedule(_ r: Reminder, center: UNUserNotificationCenter) {
        // Alarme barulhento: rajada de notificacoes a cada 60s (x10)
        // ate o Pan tocar [feito]/[snooze] ou abrir o app.
        let bursts = r.loud ? 10 : 1
        for i in 0..<bursts {
            let fire = r.date.addingTimeInterval(Double(i) * 60)
            if fire < Date() && r.repeatRule == .none { continue }
            let content = UNMutableNotificationContent()
            content.title = "[ * ] \(r.title)"
            content.body = r.note.isEmpty ? "toca pra desligar o alarme" : r.note
            content.sound = UNNotificationSound(named: UNNotificationSoundName("alarm.wav"))
            content.categoryIdentifier = "ALARM"
            content.interruptionLevel = .timeSensitive
            content.userInfo = ["id": r.id.uuidString]

            let trigger: UNNotificationTrigger
            if i == 0 && r.repeatRule != .none {
                var comps = Calendar.current.dateComponents([.hour, .minute], from: r.date)
                if r.repeatRule == .weekly {
                    comps.weekday = Calendar.current.component(.weekday, from: r.date)
                }
                trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            } else {
                let interval = max(1, fire.timeIntervalSinceNow)
                trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            }
            let req = UNNotificationRequest(identifier: "\(r.id.uuidString)-\(i)",
                                            content: content, trigger: trigger)
            center.add(req)
        }
    }

    func handleAction(id: String, action: String) {
        guard let uuid = UUID(uuidString: id),
              let r = reminders.first(where: { $0.id == uuid }) else { return }
        if action == "SNOOZE" { snooze(r) }
        if action == "DONE" { var r = r; r.done = true; update(r) }
    }
}

extension JSONDecoder {
    static var iso: JSONDecoder {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d
    }
}
extension JSONEncoder {
    static var iso: JSONEncoder {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]; return e
    }
}

import Foundation
import SwiftUI

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case none, daily, weekdays, weekly
    var id: String { rawValue }
    var label: String {
        switch self {
        case .none: return "uma vez"
        case .daily: return "todo dia"
        case .weekdays: return "seg-sex"
        case .weekly: return "semanal"
        }
    }
}

struct Reminder: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var note: String = ""
    var date: Date
    var repeatRule: RepeatRule = .none
    var colorHex: String = "#B4F36A"
    var done: Bool = false
    var snoozeMinutes: Int = 9
    var loud: Bool = true
    var updatedAt: Date = Date()
    var weekdays: [Int] = []          // 1=dom ... 7=sab (spec: repeat M..S)
    var vibrate: Bool = true
    var soundName: String = "Classic Wake"
    var color: Color { Color(hex: colorHex) }
    var repeatText: String {
        if weekdays.count == 5 && Set(weekdays) == [2,3,4,5,6] { return "Every weekday" }
        if weekdays.count == 7 { return "Every day" }
        if !weekdays.isEmpty {
            let n = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
            return weekdays.sorted().map { n[$0-1] }.joined(separator: " · ")
        }
        return repeatRule.label
    }
}

struct SyncFile: Codable { var reminders: [Reminder] }

extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var v: UInt64 = 0; Scanner(string: h).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 0xFF)/255, green: Double((v >> 8) & 0xFF)/255, blue: Double(v & 0xFF)/255)
    }
    var hexString: String {
        let ui = UIColor(self); var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r*255), Int(g*255), Int(b*255))
    }
    static let lembraBG = Color(hex: "#050505")
    static let lembraSurface = Color(hex: "#111214")
    static let lembraGlass = Color(hex: "#85888C")
    static let lembraText = Color(hex: "#F2F2F2")
    static let lembraSecondary = Color(hex: "#858585")
    static let lembraGreen = Color(hex: "#B4F36A")
}

// Spec 5.4 — oito cores
let palette: [String] = ["#B4F36A","#8EA9FF","#E7A8C9","#E6B77B","#9A91E8","#72C9C0","#E47F7F","#C2C2C2"]

extension Reminder {
    enum CodingKeys: String, CodingKey { case id,title,note,date,repeatRule,colorHex,done,snoozeMinutes,loud,updatedAt,weekdays,vibrate,soundName }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decode(String.self, forKey: .title)
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        date = try c.decode(Date.self, forKey: .date)
        repeatRule = try c.decodeIfPresent(RepeatRule.self, forKey: .repeatRule) ?? .none
        colorHex = try c.decodeIfPresent(String.self, forKey: .colorHex) ?? "#B4F36A"
        done = try c.decodeIfPresent(Bool.self, forKey: .done) ?? false
        snoozeMinutes = try c.decodeIfPresent(Int.self, forKey: .snoozeMinutes) ?? 9
        loud = try c.decodeIfPresent(Bool.self, forKey: .loud) ?? true
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
        weekdays = try c.decodeIfPresent([Int].self, forKey: .weekdays) ?? []
        vibrate = try c.decodeIfPresent(Bool.self, forKey: .vibrate) ?? true
        soundName = try c.decodeIfPresent(String.self, forKey: .soundName) ?? "Classic Wake"
    }
}

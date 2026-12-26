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
    var colorHex: String = "#FF6FAE"
    var done: Bool = false
    var snoozeMinutes: Int = 5
    var loud: Bool = true
    var updatedAt: Date = Date()

    var color: Color { Color(hex: colorHex) }
}

struct SyncFile: Codable {
    var reminders: [Reminder]
}

extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var v: UInt64 = 0
        Scanner(string: h).scanHexInt64(&v)
        let r = Double((v >> 16) & 0xFF) / 255
        let g = Double((v >> 8) & 0xFF) / 255
        let b = Double(v & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
    var hexString: String {
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}

let palette: [String] = ["#FF6FAE", "#7CF7C4", "#6EC6FF", "#B79CFF", "#FFB37C",
                         "#C6FF4D", "#FF4D4D", "#FFFFFF", "#FFD24D", "#4DFFEA"]

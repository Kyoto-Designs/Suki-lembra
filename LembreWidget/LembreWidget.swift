import SwiftUI
import WidgetKit
import ActivityKit

// [ Lembre ] Live Activity — Dynamic Island + tela bloqueada.
// Sem app group: o conteudo vem do app via ActivityKit (viavel no
// sideload unsigned; widget de home precisaria de app group).

struct LembreAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var title: String
        var time: String
        var done: Bool
    }
    var appName: String
}

private let accent = Color(red: 0.71, green: 0.95, blue: 0.42)

struct LembreLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LembreAttributes.self) { context in
            // Tela bloqueada / banner
            HStack(spacing: 12) {
                Image(systemName: context.state.done ? "checkmark.circle.fill" : "cube")
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("[ Lembre ]")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(accent)
                    Text(context.state.title)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white).lineLimit(1)
                }
                Spacer()
                Text(context.state.time)
                    .font(.system(size: 20, weight: .light, design: .rounded))
                    .foregroundStyle(.white)
            }
            .padding(16)
            .activityBackgroundTint(.black.opacity(0.85))
            .activitySystemActionForegroundColor(accent)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.state.done ? "checkmark.circle.fill" : "cube")
                        .foregroundStyle(accent)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title).lineLimit(1)
                        .font(.system(size: 15, weight: .medium))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.time)
                        .font(.system(size: 16, weight: .light, design: .rounded))
                        .foregroundStyle(accent)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.done ? "[ ✓ ] feito" : "[ Lembre ]")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.6))
                }
            } compactLeading: {
                Image(systemName: context.state.done ? "checkmark.circle.fill" : "cube")
                    .foregroundStyle(accent)
            } compactTrailing: {
                Text(context.state.time)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(accent)
            } minimal: {
                Image(systemName: context.state.done ? "checkmark.circle.fill" : "cube")
                    .foregroundStyle(accent)
            }
            .keylineTint(accent)
        }
    }
}

@main
struct LembreWidgetBundle: WidgetBundle {
    var body: some Widget {
        LembreLiveActivity()
    }
}

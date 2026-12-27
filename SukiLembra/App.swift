import SwiftUI

// [ Lembre ] UI v2 — UI-only test build.
// Tudo botao Liquid Glass oficial; linhas do relogio ASCII em tempo real
// 1x/segundo com cache por segundo. Sem store, sem notificacoes,
// sem Perlin por frame: leve, nao esquenta. (2.1.0 build 11)
@main
struct SukiLembraApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

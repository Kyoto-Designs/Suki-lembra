import SwiftUI

// [ Lembre ] — UI-only test build.
// Sem store, sem notificacoes, sem timers pesados: so a tela.
// Otimizado: ASCII pre-computado 1x, relogio atualiza 1x/segundo,
// animacoes so de transform (GPU), nada de Perlin por frame.
@main
struct SukiLembraApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

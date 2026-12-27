import SwiftUI

// MARK: - [ Lembre ] BW v2 — UI only, otimizado
// Regras de performance (o Lembra antigo lagava/esquentava):
//  - ASCII do relogio e fundo: strings pre-computadas UMA vez (static let)
//  - Relogio: TimelineView periodico de 1s (nao 60fps, nao Timer continuo)
//  - Animacao ambiente: so scale/opacity (transform GPU), pausa em background
//  - Vidro: glassEffect oficial no iOS 26+, material do sistema no fallback
//  - Zero Perlin, zero Canvas por frame, zero blur customizado

private let accent = Color(red: 0.71, green: 0.95, blue: 0.42) // #B4F36A

extension View {
    @ViewBuilder
    func glassCapsule() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: .capsule)
        } else {
            self
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 1))
        }
    }

    @ViewBuilder
    func glassRounded(_ radius: CGFloat) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: .rect(cornerRadius: radius))
        } else {
            self
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius))
                .overlay(
                    RoundedRectangle(cornerRadius: radius)
                        .strokeBorder(.white.opacity(0.14), lineWidth: 1)
                )
        }
    }
}

// MARK: ASCII pre-computado (1x na vida do app)

enum ASCIIArt {
    /// Anel do relogio: grade 41x21, caracteres densos no aro, poeira dentro.
    static let clockRing: AttributedString = {
        let cols = 41, rows = 21
        var out = AttributedString()
        for r in 0..<rows {
            var line = ""
            for c in 0..<cols {
                let x = (Double(c) - Double(cols - 1) / 2) / (Double(cols) / 2)
                let y = (Double(r) - Double(rows - 1) / 2) / (Double(rows) / 2)
                let d = (x * x + y * y).squareRoot()
                let ch: Character
                if d > 0.86 && d < 1.0 {
                    // aro: densidade varia com o angulo (vida sem animar)
                    let a = atan2(y, x)
                    let s = (sin(a * 3) + 1) / 2
                    ch = s > 0.72 ? "@" : (s > 0.45 ? "#" : (s > 0.2 ? "%" : "*"))
                } else if d <= 0.86 {
                    // poeira deterministica, bem rala
                    let h = (c * 31 + r * 57) % 23
                    ch = h == 0 ? "." : (h == 7 ? ":" : (h == 13 ? ";" : " "))
                } else {
                    ch = " "
                }
                line.append(ch)
            }
            var part = AttributedString(line + (r == rows - 1 ? "" : "\n"))
            part.foregroundColor = accent.opacity(0.9)
            out += part
        }
        return out
    }()

    /// Fundo: poeira ASCII estatica, opacidade minima. Sem movimento = sem custo.
    static let dust: String = {
        let cols = 44, rows = 60
        var lines: [String] = []
        for r in 0..<rows {
            var line = ""
            for c in 0..<cols {
                let h = (c * 17 + r * 29 + (c * r) % 11) % 31
                line.append(h == 0 ? "." : (h == 5 ? ":" : (h == 11 ? "+" : " ")))
            }
            lines.append(line)
        }
        return lines.joined(separator: "\n")
    }()
}

// MARK: Tela

struct ContentView: View {
    @State private var tab = 0
    @State private var breathing = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // poeira ASCII estatica (1 Text, custo zero por frame)
            Text(ASCIIArt.dust)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.white.opacity(0.05))
                .lineSpacing(2)
                .fixedSize()
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                header
                clock
                    .padding(.top, 18)
                nextReminder
                    .padding(.top, 26)
                upcoming
                    .padding(.top, 18)
                weekStrip
                    .padding(.top, 20)
                Spacer(minLength: 12)
                homeBar
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 10)
        }
        .preferredColorScheme(.dark)
        .onAppear { updateBreathing() }
        .onChange(of: scenePhase) { _ in updateBreathing() }
    }

    private func updateBreathing() {
        // respira so com app ativo e sem Reduce Motion
        breathing = scenePhase == .active && !reduceMotion
    }

    // MARK: Header [LBR] + perfil

    private var header: some View {
        HStack(alignment: .center) {
            Text("[LBR]")
                .font(.system(size: 22, weight: .medium, design: .monospaced))
                .foregroundStyle(.white)
            Spacer()
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(.white.opacity(0.9))
                Circle()
                    .fill(.red)
                    .frame(width: 9, height: 9)
                    .overlay(Circle().strokeBorder(.black, lineWidth: 1.5))
                    .offset(x: 1, y: 1)
            }
        }
    }

    // MARK: Relogio ASCII vivo (1 update/segundo)

    private var clock: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let cal = Calendar.current
            let comps = cal.dateComponents([.hour, .minute, .second], from: context.date)
            let sec = Double(comps.second ?? 0)
            let min = Double(comps.minute ?? 0) + sec / 60
            let hr = Double((comps.hour ?? 0) % 12) + min / 60

            ZStack {
                // anel ASCII pre-computado, respira via transform (GPU)
                Text(ASCIIArt.clockRing)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .lineSpacing(1)
                    .fixedSize()
                    .scaleEffect(breathing ? 1.015 : 0.995)
                    .opacity(breathing ? 1.0 : 0.92)
                    .animation(
                        breathing
                            ? .easeInOut(duration: 2.4).repeatForever(autoreverses: true)
                            : .easeOut(duration: 0.3),
                        value: breathing
                    )

                // rastro do ponteiro de segundos (3 capsulas baratas)
                ForEach(1...3, id: \.self) { i in
                    hand(length: 74, width: 2, color: accent.opacity(0.10 * Double(4 - i)))
                        .rotationEffect(.degrees(sec * 6 - Double(i) * 7))
                }
                hand(length: 52, width: 5, color: .white)          // hora
                    .rotationEffect(.degrees(hr * 30))
                hand(length: 74, width: 3.5, color: .white)        // minuto
                    .rotationEffect(.degrees(min * 6))
                hand(length: 80, width: 1.6, color: accent)        // segundo
                    .rotationEffect(.degrees(sec * 6))

                Circle().fill(.white).frame(width: 7, height: 7)
            }
            .frame(height: 232)
        }
    }

    private func hand(length: CGFloat, width: CGFloat, color: Color) -> some View {
        Capsule()
            .fill(color)
            .frame(width: width, height: length)
            .offset(y: -length / 2)
    }

    // MARK: Proximo lembrete (cubo + capsula de vidro)

    private var nextReminder: some View {
        HStack(spacing: 14) {
            Image(systemName: "cube")
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(.white)
                .frame(width: 62, height: 62)
                .glassRounded(20)

            VStack(alignment: .leading, spacing: 3) {
                Text("NEXT")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.6)
                    .foregroundStyle(accent)
                Text("Estudar alemao")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white)
                Text("hoje · 20:00")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer()
            Text("20:00")
                .font(.system(size: 20, weight: .light, design: .rounded))
                .foregroundStyle(.white)
        }
        .padding(16)
        .glassRounded(26)
    }

    // MARK: Lista (estatica, UI only)

    private var upcoming: some View {
        VStack(spacing: 0) {
            row(color: accent, name: "Beber agua", time: "21:30")
            divider
            row(color: .white.opacity(0.7), name: "Manga novo", time: "22:00")
            divider
            row(color: .white.opacity(0.4), name: "Dormir cedo", time: "23:15")
        }
    }

    private var divider: some View {
        Rectangle().fill(.white.opacity(0.09)).frame(height: 0.5)
            .padding(.leading, 14)
    }

    private func row(color: Color, name: String, time: String) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 3, height: 26)
            Text(name)
                .font(.system(size: 16))
                .foregroundStyle(.white.opacity(0.92))
            Spacer()
            Text(time)
                .font(.system(size: 15, design: .monospaced))
                .foregroundStyle(.white.opacity(0.55))
        }
        .frame(height: 52)
    }

    // MARK: Semana

    private var weekStrip: some View {
        HStack(spacing: 8) {
            ForEach(Array(["S", "T", "Q", "Q", "S", "S", "D"].enumerated()), id: \.offset) { i, d in
                Text(d)
                    .font(.system(size: 12, weight: i == 6 ? .bold : .regular, design: .monospaced))
                    .foregroundStyle(i == 6 ? .black : .white.opacity(0.5))
                    .frame(width: 34, height: 34)
                    .background(i == 6 ? accent : .white.opacity(0.06), in: Circle())
            }
        }
    }

    // MARK: HomeBar Liquid Glass [HOME] [STNGS] [MAKE]

    private var homeBar: some View {
        HStack(spacing: 4) {
            ForEach(Array(["[HOME]", "[STNGS]", "[MAKE]"].enumerated()), id: \.offset) { i, label in
                Button {
                    withAnimation(.snappy(duration: 0.28)) { tab = i }
                } label: {
                    Text(label)
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .foregroundStyle(tab == i ? .white : .white.opacity(0.45))
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background {
                            if tab == i {
                                Capsule().fill(.white.opacity(0.14))
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .glassCapsule()
    }
}

#Preview {
    ContentView()
}

import SwiftUI

// MARK: - [ Lembre ] UI v2 — tudo botão Liquid Glass + relógio ASCII em tempo real
// Performance (o Lembra antigo lagava/esquentava — aqui NÃO):
//  - TODO botão usa glassEffect oficial (.regular.interactive()) no iOS 26+;
//    fallback = material do sistema. Nada de blur customizado.
//  - Relógio: as LINHAS (ponteiros) são ASCII de verdade, renderizadas em
//    tempo real 1x por segundo numa grade pequena (45x23 = ~1k células).
//    Cache de 1 entrada por segundo: re-render no mesmo segundo (toque em
//    botão, rotação) reusa a string pronta, custo zero. Sem Timer de 60fps.
//  - Fundo ASCII: string estática pré-computada 1x. Zero Perlin por frame.
//  - Animação ambiente: só scale/opacity (transform GPU), pausa em background.

private let accent = Color(red: 0.71, green: 0.95, blue: 0.42) // #B4F36A

// MARK: Liquid Glass oficial para qualquer botão

enum GlassShape {
    case capsule
    case rounded(CGFloat)
    case circle
}

extension View {
    /// Liquid Glass oficial do SwiftUI (iOS 26+), interativo por padrão:
    /// o vidro reage ao toque (brilho/deformação do sistema).
    /// Fallback iOS 17–25: material do sistema + borda fina.
    @ViewBuilder
    func liquidGlass(_ shape: GlassShape, tint: Color? = nil, interactive: Bool = true) -> some View {
        if #available(iOS 26.0, *) {
            var glass = Glass.regular
            if let tint { glass = glass.tint(tint) }
            if interactive { glass = glass.interactive() }
            switch shape {
            case .capsule:
                self.glassEffect(glass, in: .capsule)
            case .rounded(let radius):
                self.glassEffect(glass, in: .rect(cornerRadius: radius))
            case .circle:
                self.glassEffect(glass, in: Circle())
            }
        } else {
            switch shape {
            case .capsule:
                self.background(.ultraThinMaterial, in: Capsule())
                    .background(tint?.opacity(0.35) ?? .clear, in: Capsule())
                    .overlay(Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 1))
            case .rounded(let radius):
                self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius))
                    .background(tint?.opacity(0.35) ?? .clear, in: RoundedRectangle(cornerRadius: radius))
                    .overlay(RoundedRectangle(cornerRadius: radius)
                        .strokeBorder(.white.opacity(0.14), lineWidth: 1))
            case .circle:
                self.background(.ultraThinMaterial, in: Circle())
                    .background(tint?.opacity(0.35) ?? .clear, in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.16), lineWidth: 1))
            }
        }
    }
}

// MARK: Relógio ASCII em tempo real (cache por segundo)

enum ASCIIClock {
    private static let cols = 45
    private static let rows = 23

    // Cache de UMA entrada: chave = segundo do dia.
    // TimelineView dispara 1x/s; qualquer re-render extra no mesmo
    // segundo devolve a string pronta sem recomputar nada.
    private static var cachedSecond = -1
    private static var cachedString = AttributedString()

    static func render(hour: Int, minute: Int, second: Int) -> AttributedString {
        let key = hour * 3600 + minute * 60 + second
        if key == cachedSecond { return cachedString }

        let secAngle = Double(second) * 6.0
        let minAngle = (Double(minute) + Double(second) / 60) * 6.0
        let hrAngle = (Double(hour % 12) + Double(minute) / 60) * 30.0

        // Ponteiros como segmentos em coordenadas normalizadas (-1...1).
        // 0° = 12h, sentido horário. Comprimento em fração do raio.
        func tip(_ degrees: Double, _ length: Double) -> (x: Double, y: Double) {
            let rad = degrees * .pi / 180
            return (sin(rad) * length, -cos(rad) * length)
        }
        let hourTip = tip(hrAngle, 0.52)
        let minTip = tip(minAngle, 0.78)
        let secTip = tip(secAngle, 0.86)
        // Rastro do ponteiro de segundos: 2 ecos atrás, bem apagados.
        let trail1 = tip(secAngle - 7, 0.86)
        let trail2 = tip(secAngle - 14, 0.86)

        func distanceToSegment(px: Double, py: Double,
                               tx: Double, ty: Double) -> Double {
            let len2 = tx * tx + ty * ty
            let t = len2 == 0 ? 0 : max(0, min(1, (px * tx + py * ty) / len2))
            let dx = px - t * tx, dy = py - t * ty
            return (dx * dx + dy * dy).squareRoot()
        }

        var out = AttributedString()
        var runText = ""
        var runColor: Color? = nil
        func flush() {
            guard !runText.isEmpty else { return }
            var part = AttributedString(runText)
            if let runColor { part.foregroundColor = runColor }
            out += part
            runText = ""
        }
        func emit(_ ch: Character, _ color: Color) {
            if color != runColor { flush(); runColor = color }
            runText.append(ch)
        }

        for r in 0..<rows {
            for c in 0..<cols {
                let x = (Double(c) - Double(cols - 1) / 2) / (Double(cols) / 2)
                let y = (Double(r) - Double(rows - 1) / 2) / (Double(rows) / 2)
                let d = (x * x + y * y).squareRoot()

                // Prioridade: centro > segundo > minuto > hora > rastro > aro > poeira
                if d < 0.07 {
                    emit("@", .white)
                } else if distanceToSegment(px: x, py: y, tx: secTip.x, ty: secTip.y) < 0.045 {
                    emit("*", accent)
                } else if distanceToSegment(px: x, py: y, tx: minTip.x, ty: minTip.y) < 0.055 {
                    emit("#", .white)
                } else if distanceToSegment(px: x, py: y, tx: hourTip.x, ty: hourTip.y) < 0.075 {
                    emit("%", .white.opacity(0.92))
                } else if distanceToSegment(px: x, py: y, tx: trail1.x, ty: trail1.y) < 0.04 {
                    emit("+", accent.opacity(0.35))
                } else if distanceToSegment(px: x, py: y, tx: trail2.x, ty: trail2.y) < 0.04 {
                    emit(".", accent.opacity(0.18))
                } else if d > 0.88 && d < 1.0 {
                    // Aro: densidade varia com o ângulo (vida sem animar)
                    let a = atan2(y, x)
                    let s = (sin(a * 3) + 1) / 2
                    emit(s > 0.72 ? "@" : (s > 0.45 ? "#" : (s > 0.2 ? "%" : "*")),
                         accent.opacity(0.85))
                } else if d <= 0.88 {
                    // Poeira determinística, bem rala
                    let h = (c * 31 + r * 57) % 23
                    emit(h == 0 ? "." : (h == 7 ? ":" : (h == 13 ? ";" : " ")),
                         accent.opacity(0.30))
                } else {
                    emit(" ", .clear)
                }
            }
            if r < rows - 1 { emit("\n", .clear) }
        }
        flush()

        cachedSecond = key
        cachedString = out
        return out
    }

    /// Fundo: poeira ASCII estática, opacidade mínima. Sem movimento = sem custo.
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
    @State private var selectedDay = 6
    @State private var selectedRow: Int? = nil
    @State private var done = false
    @State private var showDigital = false
    @State private var breathing = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // Poeira ASCII estática (1 Text, custo zero por frame)
            Text(ASCIIArtDust.text)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.white.opacity(0.05))
                .lineSpacing(2)
                .fixedSize()
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                header
                clock
                    .padding(.top, 14)
                nextReminder
                    .padding(.top, 22)
                actionButtons
                    .padding(.top, 12)
                upcoming
                    .padding(.top, 14)
                weekStrip
                    .padding(.top, 16)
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
        breathing = scenePhase == .active && !reduceMotion
    }

    // MARK: Header [LBR] + perfil — os dois são botões de vidro

    private var header: some View {
        HStack(alignment: .center) {
            Button {
                withAnimation(.snappy(duration: 0.28)) { tab = 0 }
            } label: {
                Text("[LBR]")
                    .font(.system(size: 20, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 44)
                    .liquidGlass(.capsule)
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                // UI only: toque alterna o pontinho de notificação
                withAnimation(.snappy(duration: 0.28)) { showDigital.toggle() }
            } label: {
                ZStack(alignment: .bottomTrailing) {
                    Image(systemName: "person.crop.circle")
                        .font(.system(size: 24, weight: .light))
                        .foregroundStyle(.white.opacity(0.92))
                        .frame(width: 48, height: 48)
                        .liquidGlass(.circle)
                    Circle()
                        .fill(.red)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().strokeBorder(.black, lineWidth: 1.5))
                        .offset(x: 1, y: 1)
                }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Relógio ASCII em tempo real (1 update/segundo, cache por segundo)
    // Tocar no relógio mostra/esconde a hora digital em cápsula de vidro.

    private var clock: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let comps = Calendar.current.dateComponents(
                [.hour, .minute, .second], from: context.date)
            let h = comps.hour ?? 0, m = comps.minute ?? 0, s = comps.second ?? 0

            Button {
                withAnimation(.snappy(duration: 0.28)) { showDigital.toggle() }
            } label: {
                ZStack(alignment: .bottom) {
                    Text(ASCIIClock.render(hour: h, minute: m, second: s))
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

                    if showDigital {
                        Text(String(format: "%02d:%02d:%02d", h, m, s))
                            .font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .frame(height: 36)
                            .liquidGlass(.capsule, tint: accent.opacity(0.45))
                            .offset(y: 10)
                    }
                }
                .frame(height: 232)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Próximo lembrete — cápsula inteira é botão de vidro

    private var nextReminder: some View {
        Button {
            withAnimation(.snappy(duration: 0.28)) { done.toggle() }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: done ? "checkmark" : "cube")
                    .font(.system(size: 24, weight: .light))
                    .foregroundStyle(done ? accent : .white)
                    .frame(width: 58, height: 58)
                    .liquidGlass(.rounded(19), tint: done ? accent.opacity(0.4) : nil)

                VStack(alignment: .leading, spacing: 3) {
                    Text(done ? "FEITO" : "NEXT")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(1.6)
                        .foregroundStyle(accent)
                    Text("Estudar alemao")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white)
                        .strikethrough(done, color: accent)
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
            .contentShape(RoundedRectangle(cornerRadius: 26))
            .liquidGlass(.rounded(26))
        }
        .buttonStyle(.plain)
    }

    // MARK: [FEITO] / [SNOOZE] — botões de vidro

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.snappy(duration: 0.28)) { done = true }
            } label: {
                Text("[FEITO]")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .liquidGlass(.capsule, tint: accent.opacity(0.85))
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.snappy(duration: 0.28)) { done = false }
            } label: {
                Text("[SNOOZE 9]")
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .liquidGlass(.capsule)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Lista — cada linha é botão de vidro

    private var upcoming: some View {
        VStack(spacing: 10) {
            row(index: 0, color: accent, name: "Beber agua", time: "21:30")
            row(index: 1, color: .white.opacity(0.7), name: "Manga novo", time: "22:00")
            row(index: 2, color: .white.opacity(0.4), name: "Dormir cedo", time: "23:15")
        }
    }

    private func row(index: Int, color: Color, name: String, time: String) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.28)) {
                selectedRow = selectedRow == index ? nil : index
            }
        } label: {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 3, height: 26)
                Text(name)
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.92))
                Spacer()
                Text(time)
                    .font(.system(size: 15, design: .monospaced))
                    .foregroundStyle(selectedRow == index ? accent : .white.opacity(0.55))
            }
            .padding(.horizontal, 16)
            .frame(height: 54)
            .contentShape(RoundedRectangle(cornerRadius: 19))
            .liquidGlass(.rounded(19),
                         tint: selectedRow == index ? accent.opacity(0.35) : nil)
        }
        .buttonStyle(.plain)
    }

    // MARK: Semana — cada dia é botão circular de vidro

    private var weekStrip: some View {
        HStack(spacing: 8) {
            ForEach(Array(["S", "T", "Q", "Q", "S", "S", "D"].enumerated()), id: \.offset) { i, d in
                Button {
                    withAnimation(.snappy(duration: 0.28)) { selectedDay = i }
                } label: {
                    Text(d)
                        .font(.system(size: 13, weight: selectedDay == i ? .bold : .regular,
                                      design: .monospaced))
                        .foregroundStyle(selectedDay == i ? .black : .white.opacity(0.6))
                        .frame(width: 40, height: 40)
                        .liquidGlass(.circle,
                                     tint: selectedDay == i ? accent.opacity(0.9) : nil)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: HomeBar Liquid Glass [HOME] [STNGS] [MAKE] (aprovada — mantida)
    // Barra de vidro + item selecionado com cápsula de vidro própria.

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
                        .liquidGlass(.capsule,
                                     tint: tab == i ? .white.opacity(0.35) : nil)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .liquidGlass(.capsule, interactive: false)
    }
}

// Poeira de fundo separada para não misturar com o render do relógio.
enum ASCIIArtDust {
    static let text = ASCIIClock.dust
}

#Preview {
    ContentView()
}

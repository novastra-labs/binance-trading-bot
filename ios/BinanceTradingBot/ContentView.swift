import SwiftUI
import Charts

// MARK: - Tema (Noite grafite / Dia branco pérola · platina + esmeralda)

private struct Palette {
    let dark: Bool

    var background: LinearGradient {
        dark
            ? LinearGradient(colors: [Color(red: 0.05, green: 0.06, blue: 0.07),
                                      Color(red: 0.11, green: 0.13, blue: 0.15),
                                      Color(red: 0.03, green: 0.05, blue: 0.05)],
                             startPoint: .topLeading, endPoint: .bottomTrailing)
            : LinearGradient(colors: [Color(red: 0.98, green: 0.97, blue: 0.94),
                                      Color(red: 0.93, green: 0.94, blue: 0.95),
                                      Color(red: 0.88, green: 0.92, blue: 0.91)],
                             startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var cardFill: Color { dark ? Color.white.opacity(0.07) : Color.white.opacity(0.68) }
    var cardStroke: LinearGradient {
        LinearGradient(colors: [platinum.opacity(dark ? 0.55 : 0.8),
                                emerald.opacity(0.35),
                                platinum.opacity(dark ? 0.15 : 0.35)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var text: Color { dark ? .white : Color(red: 0.10, green: 0.12, blue: 0.14) }
    var secondary: Color { dark ? Color(red: 0.72, green: 0.76, blue: 0.80)
                                : Color(red: 0.38, green: 0.42, blue: 0.46) }
    var platinum: Color { dark ? Color(red: 0.84, green: 0.87, blue: 0.91)
                               : Color(red: 0.55, green: 0.60, blue: 0.66) }
    var emerald: Color { dark ? Color(red: 0.10, green: 0.78, blue: 0.52)
                              : Color(red: 0.02, green: 0.52, blue: 0.36) }
    var danger: Color { Color(red: 0.86, green: 0.28, blue: 0.30) }
    var shadow: Color { dark ? Color.black.opacity(0.55) : Color.black.opacity(0.16) }
    var fieldFill: Color { dark ? Color.white.opacity(0.08) : Color.white.opacity(0.85) }
}

/// Card de vidro luxuoso: gradiente sutil, borda platina/esmeralda,
/// sombra profunda e cantos arredondados (efeito 3D).
private struct GlassCard: ViewModifier {
    let palette: Palette
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(palette.cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(palette.cardStroke, lineWidth: 1.2)
                    )
                    .shadow(color: palette.shadow, radius: 16, x: 0, y: 10)
                    .shadow(color: palette.emerald.opacity(0.10), radius: 24, x: 0, y: 4)
            )
    }
}

// MARK: - App

struct ContentView: View {
    @StateObject private var bot = BotEngine()
    /// "noite" (grafite) ou "dia" (branco pérola) — persistente.
    @AppStorage("themeMode") private var themeMode = "noite"

    // Campos de API: sempre começam vazios. O secret salvo NUNCA é
    // carregado para a tela — só sabemos se existe um no Keychain.
    @State private var apiKeyInput = ""
    @State private var apiSecretInput = ""
    @State private var hasSavedKey = !Keychain.load(account: "apiKey").isEmpty
    @State private var hasSavedSecret = !Keychain.load(account: "apiSecret").isEmpty
    @State private var chartMetric = "patrimonio"

    private var isDark: Bool { themeMode != "dia" }
    private var palette: Palette { Palette(dark: isDark) }

    var body: some View {
        TabView {
            inicioTab
                .tabItem { Label("Início", systemImage: "house.fill") }
            graficoTab
                .tabItem { Label("Gráfico", systemImage: "chart.line.uptrend.xyaxis") }
            operarTab
                .tabItem { Label("Operar", systemImage: "bolt.fill") }
            ajustesTab
                .tabItem { Label("Ajustes", systemImage: "gearshape.fill") }
        }
        .tint(palette.emerald)
        .preferredColorScheme(isDark ? .dark : .light)
    }

    // MARK: Estrutura de tela

    private func screen<Content: View>(_ title: String,
                                       @ViewBuilder content: () -> Content) -> some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) { content() }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
            }
            .background(palette.background.ignoresSafeArea())
            .foregroundStyle(palette.text)
            .navigationTitle(title)
        }
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content().modifier(GlassCard(palette: palette))
    }

    // MARK: - Início

    private var inicioTab: some View {
        screen("Início") {
            headerCard
            summaryCard
            miniChartCard
            controlsCard
            apiCard
            configCard
            signalSummaryCard
        }
    }

    private var headerCard: some View {
        card {
            HStack(spacing: 14) {
                Image("Logo")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(palette.cardStroke, lineWidth: 1))
                    .shadow(color: palette.shadow, radius: 8, x: 0, y: 5)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Binance Trading Bot")
                        .font(.title3.bold())
                    Text("Trader sênior · confluência e gestão de risco")
                        .font(.caption).foregroundStyle(palette.secondary)
                    paperBadge
                }
                Spacer()
                Button {
                    themeMode = isDark ? "dia" : "noite"
                } label: {
                    Image(systemName: isDark ? "sun.max.fill" : "moon.fill")
                        .font(.title3)
                        .foregroundStyle(palette.platinum)
                        .padding(10)
                        .background(Circle().fill(palette.fieldFill))
                        .overlay(Circle().stroke(palette.platinum.opacity(0.4), lineWidth: 1))
                }
                .accessibilityLabel(isDark ? "Mudar para tema Dia" : "Mudar para tema Noite")
            }
        }
    }

    private var paperBadge: some View {
        Text("PAPER · sem ordem real")
            .font(.caption2.bold())
            .foregroundStyle(palette.emerald)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Capsule().fill(palette.emerald.opacity(0.14)))
            .overlay(Capsule().stroke(palette.emerald.opacity(0.45), lineWidth: 1))
    }

    private var summaryCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(bot.status).font(.headline)
                    Spacer()
                    Circle()
                        .fill(bot.running ? palette.emerald : palette.platinum)
                        .frame(width: 10, height: 10)
                        .shadow(color: bot.running ? palette.emerald : .clear, radius: 6)
                }
                HStack(alignment: .top, spacing: 12) {
                    metric("Patrimônio", money(bot.equity))
                    metric("PnL", "\(bot.pnl >= 0 ? "+" : "")\(money(bot.pnl))",
                           color: bot.pnl >= 0 ? palette.emerald : palette.danger)
                    metric("PnL %", "\(bot.pnlPct >= 0 ? "+" : "")\(String(format: "%.2f", bot.pnlPct))%",
                           color: bot.pnl >= 0 ? palette.emerald : palette.danger)
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Progresso rumo à meta").font(.caption)
                            .foregroundStyle(palette.secondary)
                        Spacer()
                        Text("\(String(format: "%.1f", bot.progressPct))% de \(money(bot.targetEquity))")
                            .font(.caption.bold()).foregroundStyle(palette.emerald)
                    }
                    progressBar(fraction: bot.progressPct / 100)
                    Text("Arrancada \(money(bot.startingBalance)) → objetivo \(money(bot.targetEquity))")
                        .font(.caption).foregroundStyle(palette.secondary)
                }
            }
        }
    }

    private var miniChartCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Gráfico ao vivo · \(bot.symbol)").font(.headline)
                    Spacer()
                    paperBadge
                }
                if bot.points.count > 1 {
                    Chart(bot.points) { point in
                        AreaMark(x: .value("Hora", point.date),
                                 y: .value("Patrimônio", point.equity))
                        .foregroundStyle(LinearGradient(
                            colors: [palette.emerald.opacity(0.35), palette.emerald.opacity(0.02)],
                            startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.catmullRom)
                        LineMark(x: .value("Hora", point.date),
                                 y: .value("Patrimônio", point.equity))
                        .foregroundStyle(bot.pnl >= 0 ? palette.emerald : palette.danger)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))
                        .interpolationMethod(.catmullRom)
                    }
                    .frame(height: 150)
                } else {
                    Text(bot.price > 0
                         ? "Preço real: \(money(bot.price)). Toque em INICIAR OPERAÇÃO para ver a curva ao vivo."
                         : "Aguardando preço real da Binance… Toque em INICIAR OPERAÇÃO para operar em paper.")
                        .font(.caption).foregroundStyle(palette.secondary)
                        .frame(maxWidth: .infinity, minHeight: 70, alignment: .center)
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    private var controlsCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Operação (paper)").font(.headline)
                primaryButton(bot.running ? "PAUSAR" : "INICIAR OPERAÇÃO",
                              icon: bot.running ? "pause.fill" : "play.fill") {
                    bot.running ? bot.stop() : bot.start()
                }
                HStack(spacing: 12) {
                    secondaryButton("PAUSAR", icon: "pause.fill") { bot.stop() }
                    dangerButton("Parar e liquidar", icon: "power") { bot.killSwitch() }
                }
                Text("O bot compra e vende sozinho, somente em simulação (paper), com preços reais públicos da Binance. Nenhuma ordem real é enviada.")
                    .font(.caption).foregroundStyle(palette.secondary)
            }
        }
    }

    private var signalSummaryCard: some View {
        card {
            VStack(alignment: .leading, spacing: 8) {
                Text("Decisão atual · \(bot.symbol)").font(.headline)
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(bot.signal)
                        .font(.title2.bold())
                        .foregroundStyle(signalColor)
                    Text("score \(Int(bot.score))")
                        .font(.subheadline).foregroundStyle(palette.secondary)
                    Spacer()
                    Text(bot.price > 0 ? money(bot.price) : "sem preço ainda")
                        .font(.subheadline.bold())
                }
                if let first = bot.reasons.first {
                    Text(first).font(.caption).foregroundStyle(palette.secondary)
                }
                Text("API e valores editáveis ficam na primeira tela (Início).")
                    .font(.caption).foregroundStyle(palette.secondary)
            }
        }
    }

    // MARK: - Gráfico

    private var graficoTab: some View {
        screen("Gráfico") {
            card {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(bot.symbol).font(.headline)
                            Text(bot.price > 0 ? money(bot.price) : "Aguardando preço real…")
                                .font(.title3.bold())
                                .foregroundStyle(bot.pnl >= 0 ? palette.emerald : palette.danger)
                        }
                        Spacer()
                        paperBadge
                    }
                    Picker("Métrica", selection: $chartMetric) {
                        Text("Patrimônio").tag("patrimonio")
                        Text("Preço").tag("preco")
                    }
                    .pickerStyle(.segmented)

                    if bot.points.count > 1 {
                        Chart(bot.points) { point in
                            AreaMark(x: .value("Hora", point.date),
                                     y: .value(chartMetric == "preco" ? "Preço" : "Patrimônio",
                                               chartMetric == "preco" ? point.price : point.equity))
                            .foregroundStyle(LinearGradient(
                                colors: [palette.emerald.opacity(0.35), palette.emerald.opacity(0.02)],
                                startPoint: .top, endPoint: .bottom))
                            .interpolationMethod(.catmullRom)
                            LineMark(x: .value("Hora", point.date),
                                     y: .value(chartMetric == "preco" ? "Preço" : "Patrimônio",
                                               chartMetric == "preco" ? point.price : point.equity))
                            .foregroundStyle(bot.pnl >= 0 ? palette.emerald : palette.danger)
                            .lineStyle(StrokeStyle(lineWidth: 2.5))
                            .interpolationMethod(.catmullRom)
                            if let last = bot.points.last {
                                PointMark(x: .value("Hora", last.date),
                                          y: .value(chartMetric == "preco" ? "Preço" : "Patrimônio",
                                                    chartMetric == "preco" ? last.price : last.equity))
                                .foregroundStyle(bot.pnl >= 0 ? palette.emerald : palette.danger)
                                .symbolSize(90)
                            }
                        }
                        .frame(height: 230)
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: 4)) {
                                AxisGridLine()
                                AxisTick()
                                AxisValueLabel()
                            }
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading) {
                                AxisGridLine()
                                AxisTick()
                                AxisValueLabel()
                            }
                        }
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "chart.line.uptrend.xyaxis")
                                .font(.largeTitle).foregroundStyle(palette.platinum)
                            Text("Ligue o bot na aba Início para ver a curva ao vivo, com dados reais de mercado.")
                                .font(.caption).foregroundStyle(palette.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 230)
                    }
                }
            }
            card {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Resumo da sessão").font(.headline)
                    HStack(alignment: .top, spacing: 12) {
                        metric("Patrimônio", money(bot.equity))
                        metric("PnL", "\(bot.pnl >= 0 ? "+" : "")\(money(bot.pnl))",
                               color: bot.pnl >= 0 ? palette.emerald : palette.danger)
                        metric("% da meta", "\(String(format: "%.1f", bot.progressPct))%",
                               color: palette.emerald)
                    }
                    HStack(alignment: .top, spacing: 12) {
                        metric("Caixa paper", money(bot.cash))
                        metric("Posição", bot.hasPosition ? "Comprado" : "Sem posição")
                        metric("Drawdown", "\(String(format: "%.2f", bot.drawdownPct))%")
                    }
                    if let last = bot.lastTick {
                        Text("Última leitura de mercado: \(last.formatted(date: .omitted, time: .standard))")
                            .font(.caption).foregroundStyle(palette.secondary)
                    }
                }
            }
        }
    }

    // MARK: - Operar

    private var operarTab: some View {
        screen("Operar") {
            decisionCard
            positionCard
            stopsCard
            controlsCard
            logCard
        }
    }

    private var decisionCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Cérebro do bot · decisão explicável").font(.headline)
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(bot.signal).font(.title.bold()).foregroundStyle(signalColor)
                    Text("score \(Int(bot.score))")
                        .font(.subheadline).foregroundStyle(palette.secondary)
                }
                progressBar(fraction: min(1, max(0, (bot.score + 70) / 120)))
                ForEach(Array(bot.reasons.enumerated()), id: \.offset) { _, reason in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption).foregroundStyle(palette.emerald)
                            .padding(.top, 2)
                        Text(reason).font(.subheadline)
                    }
                }
                Text("Leitura: EMA 9/21/50, RSI 14 e posição entre suporte e resistência (candles de 1 min). Compra paper só com confluência forte (score ≥ 30).")
                    .font(.caption).foregroundStyle(palette.secondary)
            }
        }
    }

    private var positionCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Posição (paper)").font(.headline)
                    Spacer()
                    paperBadge
                }
                if bot.hasPosition {
                    HStack(alignment: .top, spacing: 12) {
                        metric("Ativo", bot.symbol)
                        metric("Entrada", money(bot.entry))
                        metric("Agora", bot.price > 0 ? money(bot.price) : "—")
                    }
                    HStack(alignment: .top, spacing: 12) {
                        metric("Quantidade", String(format: "%.6f", bot.qty))
                        metric("Variação", "\(bot.positionChangePct >= 0 ? "+" : "")\(String(format: "%.2f", bot.positionChangePct))%",
                               color: bot.positionChangePct >= 0 ? palette.emerald : palette.danger)
                        metric("Caixa", money(bot.cash))
                    }
                } else {
                    Text("Sem posição no momento. O bot decide sozinho quando comprar em paper — não há ordem manual nem alavancagem neste app.")
                        .font(.subheadline).foregroundStyle(palette.secondary)
                    metric("Caixa paper", money(bot.cash))
                }
            }
        }
    }

    private var stopsCard: some View {
        card {
            VStack(alignment: .leading, spacing: 8) {
                Text("Stops e travas ativas").font(.headline)
                stopRow("Stop loss da posição", "−1,5% da entrada")
                stopRow("Take profit da posição", "+3% da entrada")
                stopRow("Saída por confluência", "score ≤ −10")
                stopRow("Trava de perda total", money(bot.maxTotalLoss))
                stopRow("Drawdown máximo", "\(String(format: "%.1f", bot.maxDrawdownPct))% do pico")
                stopRow("Meta (para ao atingir)", money(bot.targetEquity))
                Text("Ao bater meta, perda ou drawdown, o bot vende em paper (se estiver comprado) e para sozinho.")
                    .font(.caption).foregroundStyle(palette.secondary)
            }
        }
    }

    private func stopRow(_ label: String, _ value: String) -> some View {
        HStack {
            Image(systemName: "shield.fill").font(.caption).foregroundStyle(palette.platinum)
            Text(label).font(.subheadline)
            Spacer()
            Text(value).font(.subheadline.bold())
        }
    }

    private var logCard: some View {
        card {
            VStack(alignment: .leading, spacing: 8) {
                Text("Operações (paper)").font(.headline)
                if bot.log.isEmpty {
                    Text("Nenhuma operação ainda nesta sessão.")
                        .font(.caption).foregroundStyle(palette.secondary)
                }
                ForEach(Array(bot.log.prefix(20).enumerated()), id: \.offset) { _, line in
                    Text(line).font(.caption)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 6).padding(.horizontal, 10)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(palette.fieldFill))
                }
            }
        }
    }

    // MARK: - Ajustes

    private var ajustesTab: some View {
        screen("Ajustes") {
            themeCard
            safetyCard
        }
    }

    private var themeCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Tema").font(.headline)
                Picker("Tema", selection: $themeMode) {
                    Label("Noite", systemImage: "moon.fill").tag("noite")
                    Label("Dia", systemImage: "sun.max.fill").tag("dia")
                }
                .pickerStyle(.segmented)
                Text(isDark ? "Noite: grafite escuro, platina e esmeralda."
                            : "Dia: branco pérola, platina e esmeralda.")
                    .font(.caption).foregroundStyle(palette.secondary)
            }
        }
    }

    private var configCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Arrancada e objetivo").font(.headline)
                numberField("Capital inicial (USDT)", $bot.startingBalance)
                numberField("Objetivo (USDT)", $bot.targetEquity)
                numberField("Perda total máx. (USDT)", $bot.maxTotalLoss)
                numberField("Drawdown máx. (%)", $bot.maxDrawdownPct)
                primaryButton("Aplicar e reiniciar paper", icon: "arrow.counterclockwise") {
                    bot.applyConfig()
                }
                Text(bot.status).font(.caption).foregroundStyle(palette.secondary)
                Text("Exemplo: arrancada 20 → objetivo 200 USDT. Valores são só da simulação; o bot para ao atingir a meta ou uma trava.")
                    .font(.caption).foregroundStyle(palette.secondary)
            }
        }
    }

    private var apiCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                Text("API Binance (Spot, sem saque)").font(.headline)
                Text(hasSavedKey || hasSavedSecret
                     ? "Chave salva no Keychain deste iPhone. Os campos abaixo servem só para trocar a chave."
                     : "Opcional. Sem chave, o bot já opera em paper com preços públicos.")
                    .font(.caption).foregroundStyle(palette.secondary)
                TextField("API key", text: $apiKeyInput)
                    .textFieldStyle(.plain)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(palette.fieldFill))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(palette.platinum.opacity(0.35), lineWidth: 1))
                SecureField(hasSavedSecret ? "API secret (salvo · nunca exibido)" : "API secret",
                            text: $apiSecretInput)
                    .textFieldStyle(.plain)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(palette.fieldFill))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(palette.platinum.opacity(0.35), lineWidth: 1))
                HStack(spacing: 10) {
                    primaryButton("Salvar no Keychain", icon: "key.fill") { saveAPI() }
                    secondaryButton("Testar conexão", icon: "antenna.radiowaves.left.and.right") {
                        testAPI()
                    }
                }
                if hasSavedKey || hasSavedSecret {
                    dangerButton("Remover chaves", icon: "trash") { removeAPI() }
                }
                Text(bot.connectionStatus).font(.caption).foregroundStyle(palette.secondary)
                Text("“Testar conexão” faz só uma leitura assinada da conta. Nunca digite sua senha da Binance aqui — crie a chave em Gerenciamento de API, com saque desativado. O secret nunca é exibido na tela.")
                    .font(.caption).foregroundStyle(palette.secondary)
            }
        }
    }

    private var safetyCard: some View {
        card {
            VStack(alignment: .leading, spacing: 8) {
                Text("Segurança").font(.headline)
                Text("• Somente paper: nenhuma ordem real, sem alavancagem e sem ordem manual.")
                Text("• Preços reais públicos da Binance; nada de dados inventados.")
                Text("• Chaves ficam no Keychain do iPhone e só são usadas no teste de leitura.")
                Text("• Sem senha da Binance, em nenhum campo.")
            }
            .font(.subheadline)
        }
    }

    // MARK: Ações de API (secret nunca volta para a tela)

    private func saveAPI() {
        var savedSomething = false
        if !apiKeyInput.isEmpty {
            Keychain.save(apiKeyInput, account: "apiKey")
            hasSavedKey = true
            savedSomething = true
        }
        if !apiSecretInput.isEmpty {
            Keychain.save(apiSecretInput, account: "apiSecret")
            hasSavedSecret = true
            savedSomething = true
        }
        apiKeyInput = ""
        apiSecretInput = ""
        bot.connectionStatus = savedSomething
            ? "Chaves salvas no Keychain deste iPhone."
            : "Digite a API key e o secret para salvar."
    }

    private func testAPI() {
        // Usa o que foi digitado agora ou o que está no Keychain,
        // sem guardar o secret em estado de tela.
        let key = apiKeyInput.isEmpty ? Keychain.load(account: "apiKey") : apiKeyInput
        let secret = apiSecretInput.isEmpty ? Keychain.load(account: "apiSecret") : apiSecretInput
        apiSecretInput = ""
        Task { await bot.testConnection(apiKey: key, secret: secret) }
    }

    private func removeAPI() {
        Keychain.delete(account: "apiKey")
        Keychain.delete(account: "apiSecret")
        apiKeyInput = ""
        apiSecretInput = ""
        hasSavedKey = false
        hasSavedSecret = false
        bot.connectionStatus = "Chaves removidas do Keychain."
    }

    // MARK: Componentes

    private var signalColor: Color {
        switch bot.signal {
        case "COMPRAR", "MANTER": return palette.emerald
        case "VENDER": return palette.danger
        default: return palette.platinum
        }
    }

    private func metric(_ label: String, _ value: String, color: Color? = nil) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(palette.secondary)
            Text(value).font(.headline).foregroundStyle(color ?? palette.text)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func progressBar(fraction: Double) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(palette.platinum.opacity(0.22))
                Capsule()
                    .fill(LinearGradient(colors: [palette.platinum, palette.emerald],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(0, min(1, fraction)) * geo.size.width)
                    .shadow(color: palette.emerald.opacity(0.45), radius: 6, x: 0, y: 2)
            }
        }
        .frame(height: 10)
    }

    private func primaryButton(_ title: String, icon: String,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
                .lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(LinearGradient(colors: [palette.emerald,
                                                  palette.emerald.opacity(0.72)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing)))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.35), lineWidth: 1))
                .shadow(color: palette.emerald.opacity(0.40), radius: 10, x: 0, y: 6)
        }
        .buttonStyle(.plain)
    }

    private func secondaryButton(_ title: String, icon: String,
                                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
                .lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(palette.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(palette.fieldFill))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(palette.platinum.opacity(0.55), lineWidth: 1))
                .shadow(color: palette.shadow, radius: 8, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }

    private func dangerButton(_ title: String, icon: String,
                              action: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
                .lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(palette.danger)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(palette.danger.opacity(0.10)))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(palette.danger.opacity(0.55), lineWidth: 1))
                .shadow(color: palette.shadow, radius: 8, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }

    private func numberField(_ label: String, _ value: Binding<Double>) -> some View {
        HStack {
            Text(label).font(.subheadline)
            Spacer()
            TextField(label, value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 110)
                .padding(.vertical, 9).padding(.horizontal, 10)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(palette.fieldFill))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(palette.platinum.opacity(0.35), lineWidth: 1))
        }
    }

    private func money(_ v: Double) -> String { "US$ " + String(format: "%.2f", v) }
}

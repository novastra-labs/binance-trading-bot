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
    @State private var symbolSearch = ""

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
                VStack(spacing: 16) {
                    VStack(spacing: 6) {
                        Image("Logo").resizable().scaledToFill()
                            .frame(width: 64, height: 64)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.cardStroke, lineWidth: 1.2))
                            .shadow(color: palette.shadow, radius: 8, x: 0, y: 5)
                    }
                    content()
                }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
            }
            .background(palette.background.ignoresSafeArea())
            .foregroundStyle(palette.text)
            .navigationBarHidden(true)
        }
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content().modifier(GlassCard(palette: palette))
    }

    // MARK: - Início

    private var inicioTab: some View {
        screen("Início") {
            metricCard(icon: "wallet.pass.fill", title: "Patrimônio") {
                Text(money(bot.equity)).font(.system(size: 32, weight: .bold))
                Text("\(bot.pnlPct >= 0 ? "↑ +" : "↓ ")\(String(format: "%.2f", bot.pnlPct))% · PnL \(bot.pnl >= 0 ? "+" : "")\(money(bot.pnl))")
                    .font(.subheadline.bold())
                    .foregroundStyle(bot.pnl >= 0 ? palette.emerald : palette.danger)
            }
            metricCard(icon: "paperplane.fill", title: "Arrancada") {
                Text(money(bot.startingBalance)).font(.title.bold())
                Text("Ganho da sessão: \(bot.pnl >= 0 ? "+" : "")\(money(bot.pnl)) · \(bot.running ? "Bot ATIVO (paper)" : "Bot parado")")
                    .font(.caption).foregroundStyle(palette.secondary)
            }
            metricCard(icon: "target", title: "Objetivo") {
                Text(money(bot.targetEquity)).font(.title.bold())
                progressBar(fraction: bot.progressPct / 100)
                Text("\(String(format: "%.0f", bot.progressPct))% · Faltam \(money(max(0, bot.targetEquity - bot.equity)))")
                    .font(.caption).foregroundStyle(palette.secondary)
            }
            card {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Progresso").font(.headline)
                    HStack(alignment: .top, spacing: 12) {
                        metric("Operações", "\(bot.tradesCount)")
                        metric("Acertos", "\(bot.winsCount) (\(String(format: "%.0f", bot.winRatePct))%)")
                        metric("Posição", bot.hasPosition ? "Comprado" : "Sem posição")
                    }
                    ligarPararRow
                    primaryButton(bot.running ? "PAUSAR" : "INICIAR OPERAÇÃO",
                                  icon: bot.running ? "pause.fill" : "play.fill") {
                        bot.running ? bot.stop() : bot.start()
                    }
                }
            }
        }
    }

    private func metricCard<Content: View>(icon: String, title: String,
                                           @ViewBuilder content: () -> Content) -> some View {
        card {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: icon).foregroundStyle(palette.emerald)
                    Text(title).font(.subheadline.bold()).foregroundStyle(palette.secondary)
                }
                content()
            }
        }
    }

    private var ligarPararRow: some View {
        HStack(spacing: 12) {
            primaryButton(bot.running ? "● Ligado" : "▶ Ligar", icon: "play.fill") {
                if !bot.running { bot.start() }
            }
            secondaryButton("Parar", icon: "stop.circle") { bot.stop() }
        }
    }

    // MARK: - Gráfico


    private var graficoTab: some View {
        screen("Gráfico") {
            card {
                VStack(alignment: .leading, spacing: 12) {
                    Text(bot.symbol).font(.title3.bold())
                    Text(bot.price > 0
                         ? "\(money(bot.price))  (\(bot.changePct >= 0 ? "+" : "")\(String(format: "%.2f", bot.changePct))% no período)"
                         : "aguardando preço real…")
                        .font(.headline)
                        .foregroundStyle(bot.changePct >= 0 ? palette.emerald : palette.danger)
                    HStack(spacing: 6) {
                        ForEach(["1m", "5m", "15m", "1h", "4h", "1d"], id: \.self) { interval in
                            Button(interval) {
                                bot.klineInterval = interval
                                Task { await bot.tick() }
                            }
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(bot.klineInterval == interval
                                ? palette.emerald.opacity(0.25) : palette.fieldFill))
                            .foregroundStyle(bot.klineInterval == interval ? palette.emerald : palette.secondary)
                        }
                    }
                    if bot.candles.count > 1 {
                        Chart(bot.candles) { point in
                            AreaMark(x: .value("Candle", point.index),
                                     y: .value("Preço", point.close))
                            .foregroundStyle(LinearGradient(
                                colors: [palette.emerald.opacity(0.35), palette.emerald.opacity(0.02)],
                                startPoint: .top, endPoint: .bottom))
                            LineMark(x: .value("Candle", point.index),
                                     y: .value("Preço", point.close))
                            .foregroundStyle(bot.changePct >= 0 ? palette.emerald : palette.danger)
                            .lineStyle(StrokeStyle(lineWidth: 2.5))
                            LineMark(x: .value("Candle", point.index),
                                     y: .value("EMA 9", point.ema9))
                            .foregroundStyle(palette.platinum)
                            .lineStyle(StrokeStyle(lineWidth: 1.5))
                            LineMark(x: .value("Candle", point.index),
                                     y: .value("EMA 21", point.ema21))
                            .foregroundStyle(palette.platinum.opacity(0.6))
                            .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                        }
                        .frame(height: 260)
                        Text("Preço (esmeralda) · EMA 9 (platina) · EMA 21 (tracejado)")
                            .font(.caption).foregroundStyle(palette.secondary)
                    } else {
                        Text("Carregando candles reais da Binance…")
                            .font(.caption).foregroundStyle(palette.secondary)
                            .frame(maxWidth: .infinity, minHeight: 180, alignment: .center)
                    }
                }
            }
            card {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Indicadores detalhados").font(.headline)
                    HStack(alignment: .top, spacing: 12) {
                        metric("EMA 9", money(bot.ema9Value))
                        metric("EMA 21", money(bot.ema21Value))
                        metric("EMA 50", money(bot.ema50Value))
                    }
                    HStack(alignment: .top, spacing: 12) {
                        metric("RSI (14)", String(format: "%.1f", bot.rsiValue))
                        metric("MACD", String(format: "%.2f", bot.macdValue))
                        metric("Histograma", String(format: "%.2f", bot.macdHist))
                    }
                    HStack(alignment: .top, spacing: 12) {
                        metric("Volume", String(format: "%.0f", bot.volumeNow))
                        metric("Vol. médio", String(format: "%.0f", bot.volumeAvg))
                        metric("Score", String(format: "%+.0f", bot.score))
                    }
                    HStack(alignment: .top, spacing: 12) {
                        metric("Suporte", money(bot.supportValue))
                        metric("Resistência", money(bot.resistanceValue))
                        metric("Timeframe", bot.klineInterval)
                    }
                }
            }
            card {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Sinal e decisão").font(.headline)
                    Text(bot.signal).font(.title2.bold()).foregroundStyle(signalColor)
                    Text("Confiança: \(String(format: "%.0f", bot.confidencePct))% · Tendência: \(bot.trendLabel)")
                        .font(.subheadline)
                    ForEach(Array(bot.reasons.enumerated()), id: \.offset) { _, reason in
                        Text("• \(reason)").font(.caption).foregroundStyle(palette.secondary)
                    }
                    ligarPararRow
                }
            }
        }
    }

    // MARK: - Operar

    private var operarTab: some View {
        screen("Operar") {
            card {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Controle do Bot").font(.headline)
                            Text("Bot: \(bot.running ? "ATIVO" : "inativo") (paper)")
                                .font(.caption).foregroundStyle(palette.secondary)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { bot.running },
                            set: { $0 ? bot.start() : bot.stop() }))
                            .labelsHidden().tint(palette.emerald)
                    }
                    ligarPararRow
                    dangerButton("Parar e liquidar paper", icon: "power") { bot.killSwitch() }
                }
            }
            card {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Risco").font(.headline)
                    Text("Risco: \(bot.riskPct < 1.5 ? "Baixo" : (bot.riskPct <= 4 ? "Moderado" : "Alto")) (\(String(format: "%.1f", bot.riskPct))%)")
                        .font(.subheadline)
                    Slider(value: $bot.riskPct, in: 0.5...10, step: 0.1)
                        .tint(palette.emerald)
                    Text("Define o tamanho da posição paper junto com o stop.")
                        .font(.caption).foregroundStyle(palette.secondary)
                }
            }
            card {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Stop Loss / Take Profit").font(.headline)
                    numberField("Stop Loss (% da entrada)", $bot.stopLossPct)
                    numberField("Take Profit (% da entrada)", $bot.takeProfitPct)
                    Text("Valores aplicados na próxima avaliação do bot.")
                        .font(.caption).foregroundStyle(palette.secondary)
                }
            }
            card {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Estratégia e tamanho da posição").font(.headline)
                    Text("Par: \(bot.symbol) · timeframe \(bot.klineInterval) · confluência EMA 9/21/50 + RSI + MACD + suporte/resistência.")
                        .font(.caption).foregroundStyle(palette.secondary)
                    numberField("Score mínimo p/ comprar", $bot.minBuyScore)
                    numberField("Teto da posição (% caixa)", $bot.positionCapPct)
                    Text("Tamanho da posição = risco ÷ stop, limitado ao teto acima.")
                        .font(.caption).foregroundStyle(palette.secondary)
                }
            }
            card {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Limites da sessão").font(.headline)
                    HStack(alignment: .top, spacing: 12) {
                        metric("Meta", money(bot.targetEquity))
                        metric("Perda máx.", money(bot.maxTotalLoss))
                        metric("Drawdown", "\(String(format: "%.0f", bot.maxDrawdownPct))%")
                    }
                    numberField("Máx. operações na sessão", $bot.maxTradesSession)
                    Text("Operações: \(bot.tradesCount) · taxa simulada 0,1% · sem alavancagem.")
                        .font(.caption).foregroundStyle(palette.secondary)
                }
            }
            positionCard
            configCard
            logCard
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
                    Text("Sem posição. O bot decide sozinho quando comprar em paper.")
                        .font(.subheadline).foregroundStyle(palette.secondary)
                    metric("Caixa paper", money(bot.cash))
                }
            }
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
            marketCard
            apiCard
            safetyCard
            card {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Versão do App").font(.headline)
                    Text("Binance Trading Bot · Início/Gráfico/Operar/Ajustes")
                        .font(.caption).foregroundStyle(palette.secondary)
                }
            }
        }
    }


    private var marketCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Mercado · tokens da Binance").font(.headline)
                if hasSavedKey && hasSavedSecret {
                    Text("Par ativo: \(bot.symbol). Busque qualquer token com par USDT, não só os pré-marcados.")
                        .font(.caption).foregroundStyle(palette.secondary)
                    HStack(spacing: 10) {
                        TextField("Buscar token (SOL, PEPE, LINK…)", text: $symbolSearch)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.characters)
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(palette.fieldFill))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(palette.platinum.opacity(0.35), lineWidth: 1))
                        Button("Buscar") { Task { await bot.searchSymbols(symbolSearch) } }
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16).padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(palette.emerald))
                    }
                    if !bot.marketStatus.isEmpty {
                        Text(bot.marketStatus).font(.caption).foregroundStyle(palette.secondary)
                    }
                    ForEach(bot.searchResults, id: \.self) { sym in
                        secondaryButton(sym + (sym == bot.symbol ? "  ● ativo" : ""),
                                        icon: "chart.line.uptrend.xyaxis") { bot.setSymbol(sym) }
                    }
                    Text("Watchlist").font(.subheadline.bold())
                    ForEach(bot.watchlist, id: \.self) { sym in
                        secondaryButton(sym + (sym == bot.symbol ? "  ● ativo" : ""),
                                        icon: "star.fill") { bot.setSymbol(sym) }
                    }
                } else {
                    Text("🔒 Busca e escolha de outros tokens liberam depois de colocar a API abaixo e testar a conexão. Por enquanto o bot opera em paper no par padrão \(bot.symbol).")
                        .font(.caption).foregroundStyle(palette.secondary)
                }
            }
        }
    }

    private var themeCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tema").font(.headline)
                        Text(isDark ? "Noite · grafite/esmeralda" : "Dia · branco pérola/esmeralda")
                            .font(.caption).foregroundStyle(palette.secondary)
                    }
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { !isDark },
                        set: { themeMode = $0 ? "dia" : "noite" }))
                        .labelsHidden().tint(palette.emerald)
                }
                Picker("Tema", selection: $themeMode) {
                    Label("Noite", systemImage: "moon.fill").tag("noite")
                    Label("Dia", systemImage: "sun.max.fill").tag("dia")
                }
                .pickerStyle(.segmented)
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
                Text("API somente leitura").font(.headline)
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

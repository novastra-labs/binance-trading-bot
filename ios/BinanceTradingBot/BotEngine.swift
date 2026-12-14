import Foundation
import CryptoKit

struct EquityPoint: Identifiable {
    let id = UUID()
    let date: Date
    let equity: Double
    let price: Double
}

struct CandlePoint: Identifiable {
    let id = UUID()
    let index: Int
    let close: Double
    let ema9: Double
    let ema21: Double
    let volume: Double
}

@MainActor
final class BotEngine: ObservableObject {
    // Config (mesmos padrões do bot original)
    @Published var startingBalance = 20.0
    @Published var targetEquity = 200.0
    @Published var maxTotalLoss = 5.0
    @Published var maxDrawdownPct = 10.0
    @Published var riskPct = 2.5
    @Published var stopLossPct = 1.5
    @Published var takeProfitPct = 3.0
    @Published var klineInterval = "1m"
    @Published var symbol = UserDefaults.standard.string(forKey: "symbol") ?? "BTCUSDT"
    @Published var watchlist: [String] = (UserDefaults.standard.string(forKey: "watchlist") ?? "BTCUSDT,ETHUSDT,SOLUSDT,BNBUSDT").split(separator: ",").map(String.init)
    @Published var searchResults: [String] = []
    @Published var marketStatus = ""
    @Published var minBuyScore = 30.0
    @Published var positionCapPct = 98.0
    @Published var maxTradesSession = 50.0

    // Estado
    @Published var running = false
    @Published var price = 0.0
    @Published var equity = 20.0
    @Published var signal = "AGUARDAR"
    @Published var score = 0.0
    @Published var reasons: [String] = ["Toque em INICIAR OPERAÇÃO para começar (paper)."]
    @Published var status = "Pausado · paper"
    @Published var points: [EquityPoint] = []
    @Published var log: [String] = []
    @Published var connectionStatus = "Nenhuma chave testada."
    @Published private(set) var rsiValue = 50.0
    @Published private(set) var macdValue = 0.0
    @Published private(set) var macdHist = 0.0
    @Published private(set) var ema9Value = 0.0
    @Published private(set) var ema21Value = 0.0
    @Published private(set) var ema50Value = 0.0
    @Published private(set) var supportValue = 0.0
    @Published private(set) var resistanceValue = 0.0
    @Published private(set) var changePct = 0.0
    @Published private(set) var volumeNow = 0.0
    @Published private(set) var volumeAvg = 0.0
    @Published private(set) var candles: [CandlePoint] = []
    @Published private(set) var tradesCount = 0
    @Published private(set) var winsCount = 0

    /// Posição paper (somente leitura para a interface).
    @Published private(set) var cash = 20.0
    @Published private(set) var qty = 0.0
    @Published private(set) var entry = 0.0
    @Published private(set) var peak = 20.0
    @Published private(set) var lastTick: Date?
    private var task: Task<Void, Never>?

    var hasPosition: Bool { qty > 0 }
    var positionChangePct: Double {
        guard hasPosition, entry > 0, price > 0 else { return 0 }
        return (price / entry - 1) * 100
    }
    var drawdownPct: Double {
        peak > 0 ? max(0, (peak - equity) / peak * 100) : 0
    }
    var pnl: Double { equity - startingBalance }
    var pnlPct: Double { startingBalance > 0 ? pnl / startingBalance * 100 : 0 }
    var confidencePct: Double { min(100, abs(score) / 75 * 100) }
    var trendLabel: String { score >= 20 ? "Alta" : (score <= -20 ? "Baixa" : "Lateral") }
    var winRatePct: Double { tradesCount > 0 ? Double(winsCount) / Double(tradesCount) * 100 : 0 }
    var progressPct: Double {
        let span = targetEquity - startingBalance
        guard span > 0 else { return 0 }
        return min(100, max(0, pnl / span * 100))
    }

    func applyConfig() {
        guard startingBalance > 0, targetEquity > startingBalance,
              maxTotalLoss > 0, maxTotalLoss < startingBalance,
              maxDrawdownPct > 0, maxDrawdownPct < 100 else {
            status = "Confira os valores: objetivo maior que a arrancada, perda menor que o capital e drawdown entre 0 e 100%."
            return
        }
        stop()
        cash = startingBalance; qty = 0; entry = 0
        equity = startingBalance; peak = startingBalance
        points = []; log = []; tradesCount = 0; winsCount = 0
        signal = "AGUARDAR"; score = 0
        reasons = ["Toque em INICIAR OPERAÇÃO para começar (paper)."]
        lastTick = nil
        status = "Configuração aplicada · paper"
    }

    func start() {
        guard !running else { return }
        guard startingBalance > 0, targetEquity > startingBalance else {
            status = "Ajuste arrancada e objetivo na primeira tela antes de iniciar."
            return
        }
        running = true
        status = "Operando · paper (sem ordem real)"
        task = Task {
            while !Task.isCancelled {
                await tick()
                try? await Task.sleep(nanoseconds: 15_000_000_000)
            }
        }
    }

    func stop() {
        running = false
        task?.cancel(); task = nil
        if status.hasPrefix("Operando") { status = "Pausado · paper" }
    }

    func killSwitch() {
        if qty > 0, price > 0 { sell(reason: "Kill switch") }
        stop()
        status = "Kill switch acionado · parado"
    }

    func setSymbol(_ sym: String) {
        let clean = sym.uppercased().replacingOccurrences(of: "/", with: "").replacingOccurrences(of: "-", with: "")
        guard !clean.isEmpty, clean != symbol else { return }
        if qty > 0, price > 0 { sell(reason: "Troca de par") }
        symbol = clean
        UserDefaults.standard.set(clean, forKey: "symbol")
        if !watchlist.contains(clean) {
            watchlist.insert(clean, at: 0)
            UserDefaults.standard.set(watchlist.joined(separator: ","), forKey: "watchlist")
        }
        candles = []; points = []; price = 0
        status = "Par ativo: \(clean) · paper"
        Task { await tick() }
    }

    /// Busca pares USDT reais na Binance (exchangeInfo público).
    func searchSymbols(_ query: String) async {
        let q = query.trimmingCharacters(in: .whitespaces).uppercased()
        guard !q.isEmpty else { marketStatus = "Digite parte do símbolo, ex.: SOL, PEPE, LINK."; return }
        marketStatus = "Buscando pares com \(q) na Binance…"
        guard let url = URL(string: "https://data-api.binance.vision/api/v3/exchangeInfo"),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let arr = root["symbols"] as? [[String: Any]] else {
            marketStatus = "Busca falhou. Tente de novo."
            return
        }
        var found: [String] = []
        for o in arr {
            guard let sym = o["symbol"] as? String,
                  (o["status"] as? String) == "TRADING",
                  (o["quoteAsset"] as? String) == "USDT",
                  sym.contains(q) else { continue }
            found.append(sym)
            if found.count >= 14 { break }
        }
        searchResults = found
        marketStatus = found.isEmpty
            ? "Nenhum par USDT ativo com \(q) na Binance."
            : "Toque num par para ativar no gráfico e na operação paper:"
    }

    func tick() async {
        guard let data = await fetchCandles(), data.closes.count >= 30,
              let last = data.closes.last else {
            reasons = ["Sem dados de mercado agora; tentando de novo."]
            return
        }
        price = last
        lastTick = Date()
        evaluate(closes: data.closes, volumes: data.volumes)
        equity = cash + qty * price
        peak = max(peak, equity)
        points.append(EquityPoint(date: Date(), equity: equity, price: price))
        if points.count > 120 { points.removeFirst(points.count - 120) }
        checkGoalAndRisk()
    }

    private func evaluate(closes: [Double], volumes: [Double]) {
        let ema9 = ema(closes, 9), ema21 = ema(closes, 21), ema50 = ema(closes, 50)
        let r = rsi(closes, 14)
        rsiValue = r
        ema9Value = ema9; ema21Value = ema21; ema50Value = ema50
        macdValue = ema(closes, 12) - ema(closes, 26)
        let cut = Array(closes.dropLast(min(9, max(0, closes.count - 10))))
        macdHist = macdValue - (ema(cut, 12) - ema(cut, 26))
        changePct = (closes.first ?? price) > 0 ? (price / (closes.first ?? price) - 1) * 100 : 0
        volumeNow = volumes.last ?? 0
        volumeAvg = volumes.isEmpty ? 0 : volumes.reduce(0, +) / Double(volumes.count)
        candles = closes.enumerated().map { i, c in
            CandlePoint(index: i, close: c,
                        ema9: ema(Array(closes.prefix(i + 1)), 9),
                        ema21: ema(Array(closes.prefix(i + 1)), 21),
                        volume: i < volumes.count ? volumes[i] : 0)
        }
        let support = closes.suffix(50).min() ?? price
        let resistance = closes.suffix(50).max() ?? price
        supportValue = support; resistanceValue = resistance
        var s = 0.0
        var why: [String] = []
        if ema9 > ema21 { s += 20; why.append("EMA 9 acima da EMA 21 (tendência de alta)") }
        else { s -= 20; why.append("EMA 9 abaixo da EMA 21") }
        if price > ema50 { s += 15; why.append("Preço acima da EMA 50") } else { s -= 15; why.append("Preço abaixo da EMA 50") }
        if r > 55 && r < 75 { s += 15; why.append("RSI \(Int(r)) com momentum saudável") }
        else if r >= 80 { s -= 20; why.append("RSI \(Int(r)) sobrecomprado") }
        else if r < 45 { s -= 10; why.append("RSI \(Int(r)) fraco") }
        else { why.append("RSI \(Int(r)) neutro") }
        let range = max(resistance - support, 0.0001)
        let posInRange = (price - support) / range
        if posInRange > 0.9 { s -= 15; why.append("Colado na resistência — não persegue preço") }
        else if posInRange < 0.25 { s += 10; why.append("Perto do suporte") }
        score = s
        reasons = why

        if qty == 0 {
            if s >= minBuyScore, Double(tradesCount) < maxTradesSession {
                signal = "COMPRAR"
                buy()
            } else { signal = "AGUARDAR" }
        } else {
            let change = entry > 0 ? (price / entry - 1) * 100 : 0
            if change <= -stopLossPct { signal = "VENDER"; sell(reason: "Stop loss \(stopLossPct)%") }
            else if change >= takeProfitPct { signal = "VENDER"; sell(reason: "Take profit \(takeProfitPct)%") }
            else if s <= -10 { signal = "VENDER"; sell(reason: "Confluência colapsou") }
            else { signal = "MANTER" }
        }
    }

    private func buy() {
        let spend = min(cash * positionCapPct / 100, equity * (riskPct / max(0.1, stopLossPct)))
        guard spend > 1, price > 0 else { return }
        let fee = spend * 0.001
        qty = (spend - fee) / price
        entry = price
        cash -= spend
        tradesCount += 1
        log.insert("COMPRA paper \(symbol) a \(fmt(price))", at: 0)
    }

    private func sell(reason: String) {
        guard qty > 0, price > 0 else { return }
        if price > entry { winsCount += 1 }
        let gross = qty * price
        cash += gross * 0.999
        log.insert("VENDA paper \(symbol) a \(fmt(price)) · \(reason)", at: 0)
        qty = 0; entry = 0
        equity = cash
    }

    private func checkGoalAndRisk() {
        if equity >= targetEquity {
            if qty > 0 { sell(reason: "Meta atingida") }
            stop(); status = "Meta atingida · parado"
        } else if equity <= startingBalance - maxTotalLoss {
            if qty > 0 { sell(reason: "Trava de perda") }
            stop(); status = "Trava de perda acionada · parado"
        } else if peak > 0, (peak - equity) / peak * 100 >= maxDrawdownPct {
            if qty > 0 { sell(reason: "Drawdown máximo") }
            stop(); status = "Drawdown máximo · parado"
        }
    }

    private func fetchCandles() async -> (closes: [Double], volumes: [Double])? {
        let urlString = "https://data-api.binance.vision/api/v3/klines?symbol=\(symbol)&interval=\(klineInterval)&limit=200"
        guard let url = URL(string: urlString),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let rows = try? JSONSerialization.jsonObject(with: data) as? [[Any]] else { return nil }
        var closes: [Double] = []
        var volumes: [Double] = []
        for row in rows {
            guard row.count > 5, let close = row[4] as? String, let c = Double(close) else { continue }
            closes.append(c)
            volumes.append(Double(row[5] as? String ?? "0") ?? 0)
        }
        return (closes, volumes)
    }

    /// Teste de conexão assinado (somente leitura). Nenhuma ordem é enviada pelo app.
    func testConnection(apiKey: String, secret: String) async {
        guard !apiKey.isEmpty, !secret.isEmpty else {
            connectionStatus = "Salve a API key e o segredo primeiro (Spot, sem saque)."
            return
        }
        let timestamp = Int(Date().timeIntervalSince1970 * 1000)
        let query = "timestamp=\(timestamp)"
        let key = SymmetricKey(data: Data(secret.utf8))
        let mac = HMAC<SHA256>.authenticationCode(for: Data(query.utf8), using: key)
        let signature = mac.map { String(format: "%02x", $0) }.joined()
        guard let url = URL(string: "https://api.binance.com/api/v3/account?\(query)&signature=\(signature)") else { return }
        var request = URLRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "X-MBX-APIKEY")
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            connectionStatus = code == 200
                ? "Conexão OK (leitura). Ordens seguem em paper."
                : "Binance respondeu HTTP \(code). Confira chave, permissões e região."
        } catch {
            connectionStatus = "Falha de rede: \(error.localizedDescription)"
        }
    }

    private func ema(_ values: [Double], _ period: Int) -> Double {
        guard let first = values.first else { return 0 }
        let k = 2.0 / Double(period + 1)
        return values.dropFirst().reduce(first) { $0 + ( $1 - $0) * k }
    }

    private func rsi(_ values: [Double], _ period: Int) -> Double {
        guard values.count > period else { return 50 }
        var gains = 0.0, losses = 0.0
        for i in (values.count - period)..<values.count {
            let diff = values[i] - values[i - 1]
            if diff >= 0 { gains += diff } else { losses -= diff }
        }
        if losses == 0 { return 100 }
        let rs = (gains / Double(period)) / (losses / Double(period))
        return 100 - 100 / (1 + rs)
    }

    private func fmt(_ v: Double) -> String { String(format: "%.2f", v) }
}

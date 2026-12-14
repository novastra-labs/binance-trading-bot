# Binance Trading Bot — iPhone (SwiftUI)

Versão iPhone do Binance Trading Bot, com navegação nativa em abas
(**Início · Gráfico · Operar · Ajustes**), visual 3D luxuoso em
**platina + esmeralda** (sem dourado), cards de vidro com borda,
sombra e cantos arredondados sobre fundo em gradiente, e a logo
platina/esmeralda no cabeçalho e como ícone do app (1024×1024).

- **Layout de referência (4 telas):** logo no topo e barra inferior.
  **Início** com cards Patrimônio, Arrancada, Objetivo e Progresso +
  Ligar/Parar e INICIAR OPERAÇÃO; **Gráfico** ao vivo (1H/24H/7D/30D)
  com Sinal, confiança, RSI e MACD + Ligar/Parar; **Operar** com
  Controle do Bot (toggle), Risco (slider), Stop Loss e Take Profit
  editáveis + Ligar/Parar; **Ajustes** com Tema Noite/Dia, API somente
  leitura (Key/Secret + testar conexão), Segurança e Versão do App.
  Valores reais da sessão paper, sem números de apresentação.
- **Tema Noite/Dia** persistente (`@AppStorage` + `preferredColorScheme`):
  Noite em grafite escuro, Dia em branco pérola. Troque no botão do
  cabeçalho ou em Ajustes — a escolha fica salva.
- **Início funcional ao abrir:** patrimônio, PnL, gráfico ao vivo,
  botão gigante **INICIAR OPERAÇÃO**, **PAUSAR**, API Key/Secret +
  testar conexão e valores editáveis (arrancada/objetivo/perda/drawdown).
  Sem tela de apresentação e sem link de repositório no app.
- **Gráfico:** curva ao vivo (Swift Charts) de patrimônio ou preço,
  só com dados reais públicos da Binance.
- **Operar:** decisão explicável (sinal, score e motivos — EMA 9/21/50,
  RSI 14, suporte/resistência), posição paper, stops/travas e histórico.
- **Ajustes:** tema e segurança. Valores e API ficam na primeira tela.

> **Paper somente.** O bot compra e vende sozinho **em simulação**,
> com preços reais públicos. **Nenhuma ordem real é enviada pelo app**,
> sem alavancagem e sem ordem manual. A API key (Spot, **sem saque**)
> fica no Keychain do iPhone e só é usada no botão “Testar conexão”
> (leitura assinada da conta). O secret nunca é exibido na tela e
> nunca digite sua senha da Binance no app. Ao bater meta, perda ou
> drawdown, o bot encerra a posição paper e para sozinho.

## O que tem no zip

- `BinanceTradingBot.xcodeproj` — projeto Xcode pronto para abrir.
- `BinanceTradingBot/` — código SwiftUI (app, interface, motor, Keychain)
  e `Assets.xcassets` (AppIcon 1024 e Logo).
- `project.yml` — alternativa via XcodeGen (`xcodegen generate`).
- `INSTALL_IPHONE.md` — como instalar no seu iPhone (leia: tem um
  passo de assinatura que só você pode fazer).

## Verdade sobre “APK” e iPhone

- **APK é Android.** iPhone usa **IPA**, e a Apple só deixa instalar
  IPA assinado com certificado de desenvolvedor Apple (seu Apple ID
  no Xcode, ou conta paga do Apple Developer Program).
- Este zip é o **projeto-fonte completo**, não um IPA instalável:
  sem um Mac com Xcode e a sua assinatura, não existe arquivo que
  instale direto no iPhone — qualquer “IPA pronto” sem isso seria falso.
- Com o Xcode aberto e seu Apple ID selecionado, instalar no seu
  próprio iPhone leva poucos minutos (passo a passo no INSTALL).

## Atualização 2026-12-14

- Topo só com a logo oficial (sem título da seção; nomes ficam na barra inferior).
- Gráfico detalhado: preço, EMA 9/21, timeframes 1m–1d, variação,
  RSI/MACD/volume/suporte/resistência e sinal explicável.
- Operar estendido: estratégia (score mínimo), teto/tamanho da posição,
  limites da sessão e máximo de operações, além de controle/risco/stop/take.
- Ajustes: busca de outros tokens USDT da Binance + watchlist, liberadas
  somente depois de salvar a API; par ativo alimenta gráfico e paper.

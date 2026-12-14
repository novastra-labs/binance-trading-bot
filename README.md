<div align="center">

<img src="docs/assets/logo.png" width="180" alt="Binance Trading Bot logo">

# Binance Trading Bot

**Exclusivo para Binance Spot · Android · iOS · Terminal/CLI · Python core — paper trading com leitura de gráfico explicável**

**[▶ Abrir a página de apresentação no navegador](https://novastra-labs.github.io/binance-trading-bot/)**

[![CI](https://github.com/DevJosueflores/binance-trading-bot/actions/workflows/ci.yml/badge.svg)](https://github.com/DevJosueflores/binance-trading-bot/actions/workflows/ci.yml)
![Paper first](https://img.shields.io/badge/modo-paper%20(simula%C3%A7%C3%A3o)-10b981)
![Sem ordem real](https://img.shields.io/badge/ordem%20real-bloqueada-334155)

<img src="docs/assets/terminal-chart-loop.gif" width="860" alt="Loop da tela de computador do bot aberta pelo terminal, com o gráfico ao vivo subindo e descendo">

</div>

> **Paper (simulação) é o padrão em todas as versões.** Nenhuma ordem real é
> enviada. Nunca digite sua senha da Binance neste projeto: a conexão opcional
> é só por **API key Spot sem permissão de saque**, e o teste de conexão é
> somente leitura. Não há promessa de lucro — trading envolve risco de perda.

## Que tipo de trader ele é

Ele é um **trader Spot intraday de tendência e confluência, seletivo e
defensivo, feito exclusivamente para a Binance** — dados, pares e API são
da Binance Spot; não é um bot multi-exchange. Não opera por impulso, não usa alavancagem, não faz martingale
e não tenta acertar cada movimento do gráfico. A função dele é esperar uma
oportunidade com contexto favorável, entrar com plano definido e sair quando
o plano é invalidado, o alvo é atingido ou uma trava de risco dispara.

Na prática, ele combina estrutura de mercado (HH/HL contra LH/LL),
suporte e resistência, EMA 9/21/50, força da tendência, RSI, MACD, volume,
volatilidade e um timeframe maior como filtro. Só considera entrada quando
esses sinais apontam na mesma direção, o score de confluência atinge o
mínimo e a relação risco/retorno compensa. Se o cenário está fraco, lateral,
volátil demais ou o preço já esticou, ele **aguarda e explica o motivo**.

## Funções do bot

- **Ler o mercado** — acompanha candles e preço do par configurado
  (padrão BTCUSDT) e identifica tendência, estrutura, suporte, resistência,
  momentum, volume e regime de volatilidade.
- **Decidir sozinho** — classifica o momento como comprar, vender ou
  aguardar, com score de confluência e motivos visíveis para cada decisão.
- **Planejar a operação** — define entrada, stop de invalidação, alvo e
  relação risco/retorno antes de abrir uma posição em paper.
- **Controlar compra e venda** — abre e encerra a posição simulada quando
  as regras de entrada e saída são atendidas, sem ordem manual.
- **Trabalhar por meta** — recebe o valor de arrancada e o valor objetivo;
  ao atingir o objetivo, encerra a posição simulada e para.
- **Proteger o capital** — aplica teto por posição, risco por operação,
  stop loss, take profit, cooldown, perda diária e total máximas,
  drawdown máximo e kill switch.
- **Mostrar o resultado** — exibe patrimônio, PnL, percentual alcançado,
  progresso até a meta, gráfico ao vivo, posição atual e histórico. O
  gráfico é o mesmo em todo lugar — Android, iOS e terminal seguem o
  estilo do loop de apresentação (linha esmeralda suavizada, área menta,
  grade leve e ponto ao vivo pulsante); padrão em
  [`docs/CHART_STYLE.md`](docs/CHART_STYLE.md).
- **Permitir configuração** — arrancada, objetivo, limites de perda e
  drawdown podem ser ajustados nas telas de opções.
- **Testar antes de confiar** — o core Python inclui backtest offline,
  testes automatizados e teste de conexão somente leitura da API.
- **Funcionar em várias telas** — Android, iOS e tela de computador pelo
  terminal, com menus Início, Gráfico, Operar e Ajustes e temas Noite/Dia.

## O aplicativo

Mesma estrutura nativa no Android e no iOS, com menus **Início · Gráfico ·
Operar · Ajustes**, tema **Noite/Dia** persistente e identidade platina +
esmeralda em visual 3D luxuoso (grafite no escuro, branco pérola no claro).

<img src="docs/assets/screens-dark.png" width="860" alt="Telas do app no tema Noite: Início, Gráfico, Operar e Ajustes">

<img src="docs/assets/screens-light.png" width="860" alt="Telas do app no tema Dia: Início, Gráfico, Operar e Ajustes">

### Tela de computador pelo terminal

Quem preferir usar pelo terminal abre a tela desktop com o mesmo design
(menus, temas Noite/Dia, logo e gráfico ao vivo) com um comando — ver
[Terminal / CLI](#terminal--cli). Imagem de apresentação do conceito;
os valores são ilustrativos e o modo real do projeto é paper.

<img src="docs/assets/desktop-terminal.png" width="860" alt="Apresentação da tela de computador do bot aberta pelo terminal">

- **Início** — patrimônio, PnL, progresso da meta, ligar/parar e kill switch.
- **Gráfico** — gráfico ao vivo de patrimônio/preço e resumo da sessão.
- **Operar** — o bot controla compra e venda **em paper**: sinal, score e
  motivos explicáveis (EMA 9/21/50, RSI, suporte/resistência), posição,
  stops e histórico. Sem alavancagem e sem ordem manual.
- **Ajustes** — tema Noite/Dia, arrancada/objetivo/perda/drawdown
  configuráveis e API somente leitura (segredo no Keychain/Keystore, nunca
  exibido).

### Arrancada → objetivo

Você informa o **valor de arrancada** e o **valor objetivo** (ex.: 20 → 200
USDT, só um exemplo). O bot opera em paper a partir da arrancada e para ao
atingir o objetivo — ou antes, se uma trava rígida disparar: perda total
máxima, perda diária máxima ou drawdown máximo. Tudo configurável.

## Estrutura do repositório

```text
android/   App Android nativo (Java, sem WebView) + build.sh do APK
ios/       App iOS nativo (SwiftUI) + projeto Xcode
core/      Motor Python: estratégia, risco, paper broker, dashboard e CLI
docs/      Segurança, estratégia e imagens/loop de apresentação
```

## Terminal / CLI

O core Python roda direto no terminal, sem instalar dependências
(Python 3.10+):

```bash
cd core
PYTHONPATH=src python3 -m binance_bot desktop      # abre a tela desktop no navegador
PYTHONPATH=src python3 -m binance_bot status       # config segura, sem segredos
PYTHONPATH=src python3 -m binance_bot tick         # um tick paper (dados públicos)
PYTHONPATH=src python3 -m binance_bot backtest     # backtest sintético offline
PYTHONPATH=src python3 -m binance_bot serve        # dashboard http://127.0.0.1:8765
PYTHONPATH=src python3 -m binance_bot serve --starting-balance 20 --target-equity 200
PYTHONPATH=src python3 -m binance_bot check-connection   # teste read-only da API key
python3 -m unittest discover -s tests -v           # testes do core
```

O comando `desktop` abre a **tela de computador** do bot no navegador
(http://127.0.0.1:8765) com o mesmo design dos apps: menus
Início/Gráfico/Operar/Ajustes, tema Noite/Dia, logo e gráfico ao vivo —
tudo em paper, sem ordem real. `serve` sobe a mesma tela sem abrir o
navegador automaticamente.

Instalando o pacote (`pip install .` dentro de `core/`), o mesmo acesso vira
o comando `binance-bot <desktop|status|tick|backtest|serve|check-connection>`.

Chaves, se você quiser testar a conexão, só por variável de ambiente e com
saque **desabilitado** na Binance (Gerenciamento de API):

```bash
export BINANCE_API_KEY="..."      # Spot, sem saque, whitelist de IP
export BINANCE_API_SECRET="..."   # nunca commite, nunca cole em chat
```

## Android

**Baixar o APK pronto:**
[`downloads/binance-trading-bot.apk`](downloads/binance-trading-bot.apk)
(também na [release v0.1.0](https://github.com/DevJosueflores/binance-trading-bot/releases/tag/v0.1.0)).

Para compilar do código:

```bash
cd android
./build.sh    # gera o APK (aapt2 -> javac -> d8 -> zipalign -> apksigner)
```

Instale o APK gerado no celular Android (permita instalar de fonte
desconhecida se o sistema pedir). Requer Android SDK local para compilar.

## iOS

**Baixar o projeto iOS pronto:**
[`downloads/binance-trading-bot-ios.zip`](downloads/binance-trading-bot-ios.zip)
(também na [release v0.1.0](https://github.com/DevJosueflores/binance-trading-bot/releases/tag/v0.1.0)).

Abra `ios/BinanceTradingBot.xcodeproj` no Xcode (Mac), selecione seu Apple ID
em *Signing & Capabilities* e rode no iPhone. Por regra da Apple, não existe
instalação direta sem assinatura: conta gratuita vale 7 dias; TestFlight/App
Store exigem o Apple Developer Program. Detalhes em `ios/INSTALL_IPHONE.md`.

## Como o bot decide

A decisão é explicável, sem caixa-preta: cada sinal mostra os componentes
que pesaram no score e, quando ele aguarda, o que ainda falta para entrar.
A saída acontece por alvo, stop, perda de confluência, virada de estrutura,
momentum extremo ou rejeição em resistência — sempre respeitando as travas
de risco. A leitura completa, os critérios de entrada e saída e os limites
honestos da estratégia estão em [`docs/STRATEGY.md`](docs/STRATEGY.md);
a parte de chaves e permissões está em
[`docs/SECURITY.md`](docs/SECURITY.md).

## Segurança e risco — leia

- Paper por padrão; ordem real bloqueada por gates no core e inexistente
  nos apps (só leitura de conta no teste de conexão).
- Nunca use senha da Binance. API key somente Spot, **sem saque**, com
  whitelist de IP. Segredos ficam no Keychain (iOS), Keystore (Android) ou
  variável de ambiente (CLI) — nunca no código nem no repositório.
- Backtest e simulação não preveem resultado futuro. Cripto é volátil;
  você pode perder dinheiro operando de verdade em qualquer plataforma.

## Contribuir — portas abertas

O projeto está **aberto a contribuidores**. Você não precisa de autorização
prévia para fazer fork, pegar uma issue aberta e abrir um PR. As
oportunidades atuais estão nas issues
[`help wanted`](https://github.com/DevJosueflores/binance-trading-bot/labels/help%20wanted):

- [#1 Indicadores explicáveis novos no core Python](https://github.com/DevJosueflores/binance-trading-bot/issues/1)
- [#2 Acessibilidade e localização Android/iOS](https://github.com/DevJosueflores/binance-trading-bot/issues/2)
- [#3 Testes da tela desktop e da CLI](https://github.com/DevJosueflores/binance-trading-bot/issues/3) — boa primeira issue
- [#4 Backtest com dados históricos reais da Binance](https://github.com/DevJosueflores/binance-trading-bot/issues/4)
- [#5 Alertas e relatório da sessão](https://github.com/DevJosueflores/binance-trading-bot/issues/5)
- [#6 Gráfico com candles e indicadores nos apps](https://github.com/DevJosueflores/binance-trading-bot/issues/6)
- [#7 Revisão de segurança da API key e dos gates](https://github.com/DevJosueflores/binance-trading-bot/issues/7)
- [#8 Guia de primeiros passos e tradução](https://github.com/DevJosueflores/binance-trading-bot/issues/8) — boa primeira issue
- [#9 Testes automatizados Android/iOS e CI mobile](https://github.com/DevJosueflores/binance-trading-bot/issues/9)

Também dá para propor ideias novas em
[Discussions](https://github.com/DevJosueflores/binance-trading-bot/discussions)
ou abrir uma issue. Veja o passo a passo em
[`CONTRIBUTING.md`](CONTRIBUTING.md).

Regras da casa: **exclusivo para Binance Spot**; **real, não simulado
disfarçado**; paper primeiro; nada de promessa de lucro; segredo nunca no
código, issue ou PR. Todo merge passa por revisão de mérito, testes
rigorosos e aprovação final do mantenedor.

---

## English summary

Native **Android** (Java) and **iOS** (SwiftUI) apps plus a dependency-free
**Python core/CLI** for paper trading on Binance Spot public data. Same
structure everywhere: Home · Chart · Trade · Settings, persistent Night/Day
theme, configurable starting balance and target equity, live chart,
explainable signal (EMA/RSI/support-resistance/confluence score), hard risk
stops and kill switch. **Paper by default — no real orders are sent**; the
optional API-key check is read-only (Spot key, withdrawals disabled). Run the
CLI with `PYTHONPATH=src python3 -m binance_bot <status|tick|backtest|serve>`
inside `core/`. iOS installation requires Apple signing (Xcode/TestFlight).

## Licença

[MIT](LICENSE)

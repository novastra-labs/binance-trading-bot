# Binance Trading Bot — Android (APK)

Versão Android nativa (Java, arquivo único `MainActivity.java`, sem Gradle,
sem WebView e sem dependências) do bot.

## Interface

- **Menu inferior nativo** com 4 telas, nesta ordem:
  **Início funcional ao abrir** (equity, gráfico ao vivo, botão gigante
  **INICIAR OPERAÇÃO**, **PAUSAR**, API Key/Secret + testar conexão e
  valores editáveis), **Gráfico** (indicadores e decisão explicável),
  **Operar** (posição e histórico) e **Ajustes** (tema e segurança).
  Sem tela de apresentação e sem link de repositório no app.
- **Layout de referência (4 telas):** logo no topo e barra inferior.
  **Início** com cards Patrimônio, Arrancada, Objetivo e Progresso +
  Ligar/Parar e INICIAR OPERAÇÃO; **Gráfico** ao vivo (1H/24H/7D/30D)
  com Sinal, confiança, RSI e MACD + Ligar/Parar; **Operar** com
  Controle do Bot, Risco (slider), Stop Loss e Take Profit editáveis +
  Ligar/Parar; **Ajustes** com Tema Noite/Dia, API somente leitura
  (Key/Secret + testar conexão), Segurança e Versão do App.
  Valores reais da sessão paper, sem números de apresentação.
- **Tema Noite/Dia persistente** (SharedPreferences): Noite em grafite escuro,
  Dia em branco pérola; identidade platina + esmeralda, sem dourado.
- Visual 3D luxuoso: fundo com gradiente, cards arredondados com borda clara
  e sombra/elevação, botões esmeralda com gradiente e profundidade.
- Logo platina/esmeralda como ícone do launcher (todas as densidades em
  `res/mipmap-*`) e no cabeçalho (`res/drawable-nodpi/logo.png`).

## Funcionamento

- **Arrancada / objetivo / perda máxima configuráveis e persistentes**
  (padrão 20 → 200 USDT), com progresso, PnL e % da meta.
- **Gráfico ao vivo** (equity paper + preço BTC/USDT, canvas), atualizado a
  cada 15 s com preços reais públicos da Binance.
- **Cérebro do bot explicável**: EMA 9/21/50, RSI (14), suporte/resistência,
  score e os motivos de cada decisão.
- O bot controla compra/venda **somente em paper** (simulação): compra com
  score ≥ 30; vende com score ≤ −20, stop/take profit editáveis (padrão −1,5% / +3%).
- **INICIAR OPERAÇÃO / PAUSAR na primeira tela e kill switch** (para e liquida a posição paper).
- **Travas**: para ao atingir o objetivo, a perda máxima ou drawdown de
  10% do pico.
- Sem alavancagem, sem ordem manual e **nenhuma ordem real** é enviada.
  Resultados paper não são resultados reais.

## API e segurança

- Painel de API apenas para **teste de leitura assinado** (HMAC) da conta.
  Use chave Spot **sem permissão de saque**; nunca informe login/senha da
  Binance.
- Key e secret **não são guardados em texto puro**: são criptografados com
  **AES/GCM via Android Keystore** e só o texto cifrado vai para
  SharedPreferences. Chaves antigas em texto puro (versões anteriores) são
  migradas e apagadas na abertura.
- O secret salvo **nunca é exibido**: o campo fica vazio/mascarado, com aviso
  de que há chaves salvas. Há botão para apagar as chaves do aparelho.

## Instalar

Baixe `binance-trading-bot.apk`, abra no Android e permita "instalar apps
desconhecidos" para o app que abrir o arquivo, se o sistema pedir.
APK assinado com chave de debug (instalação direta / sideload). Para
publicar na Play Store seria preciso chave de release própria + AAB.

## Build manual (sem Gradle)

Requer JDK 17 + Android SDK (platform android-34, build-tools com
aapt2/d8/zipalign/apksigner):

```sh
export PATH="$HOME/toolchain/jdk-17.0.21.1+2/bin:$PATH"  # ajuste ao seu JDK
./build.sh   # gera ~/workspace/your_files/binance-trading-bot.apk
```

O `build.sh` compila recursos, Java e dex, faz zipalign, assina e verifica
com `apksigner verify`, imprimindo tamanho e SHA-256 do APK.

## Atualização 2026-12-14

- Topo só com a logo oficial (sem título da seção; nomes ficam na barra inferior).
- Gráfico detalhado: preço, EMA 9/21, volume, timeframes 1m–1d, variação,
  RSI/MACD/suporte/resistência e sinal explicável.
- Operar estendido: estratégia (score mínimo), teto/tamanho da posição,
  limites da sessão e máximo de operações, além de controle/risco/stop/take.
- Ajustes: busca de outros tokens USDT da Binance + watchlist, liberadas
  somente depois de salvar/testar a API; par ativo alimenta gráfico e paper.

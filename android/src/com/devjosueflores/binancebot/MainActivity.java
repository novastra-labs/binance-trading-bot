package com.devjosueflores.binancebot;

import android.app.Activity;
import android.content.SharedPreferences;
import android.content.res.ColorStateList;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.DashPathEffect;
import android.graphics.LinearGradient;
import android.graphics.Outline;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.StateListDrawable;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.text.InputType;
import android.util.Base64;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewOutlineProvider;
import android.widget.Button;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.ScrollView;
import android.widget.TextView;

import org.json.JSONArray;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.Mac;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;

/**
 * Binance Trading Bot (Android nativo, arquivo único, sem WebView).
 *
 * - Primeira tela funcional ao abrir: gráfico, API, valores editáveis e
 *   INICIAR OPERAÇÃO/PAUSAR. Menu inferior: Início / Gráfico / Operar / Ajustes.
 * - Tema Noite (grafite escuro) / Dia (branco pérola), platina + esmeralda,
 *   persistente em SharedPreferences.
 * - Paper somente: preços reais públicos da Binance, compra/venda simuladas
 *   controladas pelo bot. Nenhuma ordem real, sem alavancagem, sem ordem manual.
 * - API somente teste de leitura assinado (HMAC). Key/secret são criptografados
 *   com AES/GCM via Android Keystore antes de ir para SharedPreferences;
 *   o secret salvo nunca é exibido. Sem senha da Binance.
 */
public class MainActivity extends Activity {
    private static final String KL =
            "https://data-api.binance.vision/api/v3/klines?symbol=BTCUSDT&interval=1m&limit=120";
    private static final String KEY_ALIAS = "binance_bot_api_keys";
    private static final String[] TAB_ICONS = {"⌂", "↗", "◉", "⚙"};
    private static final String[] TAB_LABELS = {"Início", "Gráfico", "Operar", "Ajustes"};

    private final Handler ui = new Handler(Looper.getMainLooper());
    private final ExecutorService io = Executors.newSingleThreadExecutor();
    private SharedPreferences prefs;

    // Tema / paleta (platina + esmeralda; sem dourado)
    private boolean nightTheme = true;
    private int cBgTop, cBgBottom, cCardTop, cCardBottom, cInput, cBorder,
            cText, cMuted, cPlatinum, cEmerald, cEmeraldBright, cEmeraldDeep, cRed;

    // Navegação
    private int currentTab = 0;
    private final View[] screens = new View[4];
    private final Button[] navBtns = new Button[4];

    // Views atualizadas em refresh()
    private TextView equityTv, pnlTv, metaTv, statusHome, signalHome, signalFull,
            statsTv, posTv, operStatus, logView, apiHintTv;
    private ProgressBar progressBar;
    private ChartView chart, miniChart;
    private Button btnToggleHome, btnToggle, btnPauseHome, btnPause;
    private EditText inStart, inTarget, inLoss, inKey, inSecret;

    // Estado do bot (paper, em memória)
    private boolean running = false, inPosition = false, fetching = false, scheduled = false;
    private double startBal = 20, target = 200, maxLoss = 5;
    private double cash = 20, qty = 0, entry = 0, peak = 20, lastPrice = 0;
    private final List<Double> equityHist = new ArrayList<>();
    private final List<Double> priceHist = new ArrayList<>();
    private final StringBuilder logBuf = new StringBuilder();
    private String lastNote = "Parado. API opcional: toque em INICIAR OPERAÇÃO.";

    // Último sinal calculado (explicável)
    private boolean hasData = false;
    private String signalAction = "AGUARDAR";
    private String signalReasons = "Aguardando dados reais de mercado…";
    private int signalScore = 0;
    private double ema9, ema21, ema50, rsiVal, support, resistance;

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        prefs = getSharedPreferences("bot", MODE_PRIVATE);
        nightTheme = prefs.getBoolean("theme_night", true);
        startBal = prefs.getFloat("start", 20f);
        target = prefs.getFloat("target", 200f);
        maxLoss = prefs.getFloat("loss", 5f);
        cash = startBal;
        peak = startBal;
        migrateLegacyPlaintextKeys();
        buildUI();
        tick();
    }

    @Override protected void onDestroy() {
        ui.removeCallbacksAndMessages(null);
        io.shutdownNow();
        super.onDestroy();
    }

    // ------------------------------------------------------------------ tema
    private void applyPalette() {
        if (nightTheme) {
            cBgTop = Color.rgb(10, 13, 18);        // grafite escuro
            cBgBottom = Color.rgb(24, 30, 39);
            cCardTop = Color.rgb(34, 41, 53);
            cCardBottom = Color.rgb(21, 27, 36);
            cInput = Color.rgb(16, 21, 28);
            cBorder = Color.argb(110, 199, 208, 220); // platina translúcida
            cText = Color.rgb(238, 241, 245);
            cMuted = Color.rgb(158, 168, 182);
            cPlatinum = Color.rgb(199, 208, 220);
            cEmerald = Color.rgb(16, 185, 129);
            cEmeraldBright = Color.rgb(52, 211, 153);
            cEmeraldDeep = Color.rgb(4, 120, 87);
            cRed = Color.rgb(248, 113, 113);
        } else {
            cBgTop = Color.rgb(250, 249, 246);     // branco pérola
            cBgBottom = Color.rgb(233, 236, 239);
            cCardTop = Color.rgb(255, 255, 255);
            cCardBottom = Color.rgb(242, 244, 246);
            cInput = Color.rgb(248, 249, 250);
            cBorder = Color.argb(160, 176, 186, 198); // platina
            cText = Color.rgb(24, 29, 37);
            cMuted = Color.rgb(92, 102, 115);
            cPlatinum = Color.rgb(120, 132, 145);
            cEmerald = Color.rgb(4, 140, 95);
            cEmeraldBright = Color.rgb(16, 185, 129);
            cEmeraldDeep = Color.rgb(3, 105, 72);
            cRed = Color.rgb(200, 45, 55);
        }
        getWindow().setStatusBarColor(cBgTop);
        getWindow().setNavigationBarColor(cBgBottom);
        View decor = getWindow().getDecorView();
        int flags = decor.getSystemUiVisibility();
        if (nightTheme) flags &= ~View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR;
        else flags |= View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR;
        decor.setSystemUiVisibility(flags);
    }

    private void setTheme(boolean night) {
        if (night == nightTheme) return;
        nightTheme = night;
        prefs.edit().putBoolean("theme_night", night).apply();
        buildUI(); // reconstrói a UI mantendo estado do bot e aba atual
    }

    // ------------------------------------------------------------- construção
    private int dp(float v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }

    private GradientDrawable grad(int top, int bottom, float radiusDp, int strokeColor) {
        GradientDrawable g = new GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM, new int[]{top, bottom});
        g.setCornerRadius(dp(radiusDp));
        if (strokeColor != 0) g.setStroke(Math.max(1, dp(1)), strokeColor);
        return g;
    }

    private LinearLayout.LayoutParams lp(int w, int h) {
        return new LinearLayout.LayoutParams(w, h);
    }

    private LinearLayout.LayoutParams lpMargin(int w, int h, int top, int bottom) {
        LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(w, h);
        p.topMargin = dp(top);
        p.bottomMargin = dp(bottom);
        return p;
    }

    /** Card 3D: gradiente, cantos arredondados, borda platina e elevação/sombra. */
    private LinearLayout card() {
        LinearLayout c = new LinearLayout(this);
        c.setOrientation(LinearLayout.VERTICAL);
        c.setPadding(dp(18), dp(16), dp(18), dp(16));
        c.setBackground(grad(cCardTop, cCardBottom, 20, cBorder));
        c.setElevation(dp(7));
        c.setLayoutParams(lpMargin(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT, 0, 14));
        return c;
    }

    private TextView tv(String s, float sp, int color, boolean bold) {
        TextView t = new TextView(this);
        t.setText(s);
        t.setTextSize(sp);
        t.setTextColor(color);
        if (bold) t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setLineSpacing(0, 1.15f);
        return t;
    }

    private TextView cardTitle(String s) {
        TextView t = tv(s, 16, cText, true);
        t.setLayoutParams(lpMargin(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT, 0, 8));
        return t;
    }

    private TextView label(String s) {
        TextView t = tv(s, 13, cMuted, false);
        t.setLayoutParams(lpMargin(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT, 10, 4));
        return t;
    }

    private Button baseButton(String text) {
        Button b = new Button(this);
        b.setText(text);
        b.setAllCaps(false);
        b.setTextSize(16);
        b.setTypeface(Typeface.DEFAULT_BOLD);
        b.setPadding(dp(16), dp(13), dp(16), dp(13));
        b.setElevation(dp(5));
        b.setStateListAnimator(null);
        b.setLayoutParams(lpMargin(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT, 10, 0));
        return b;
    }

    /** Botão esmeralda com profundidade (gradiente + borda clara + sombra + estado pressionado). */
    private Button primaryButton(String text) {
        Button b = baseButton(text);
        b.setTextColor(Color.WHITE);
        StateListDrawable s = new StateListDrawable();
        s.addState(new int[]{android.R.attr.state_pressed},
                grad(cEmeraldDeep, cEmeraldDeep, 16, cEmeraldBright));
        s.addState(new int[]{}, grad(cEmeraldBright, cEmeraldDeep, 16,
                Color.argb(150, 220, 245, 235)));
        b.setBackground(s);
        return b;
    }

    private Button secondaryButton(String text) {
        Button b = baseButton(text);
        b.setTextColor(cText);
        StateListDrawable s = new StateListDrawable();
        s.addState(new int[]{android.R.attr.state_pressed},
                grad(cCardBottom, cCardBottom, 16, cPlatinum));
        s.addState(new int[]{}, grad(cCardTop, cCardBottom, 16, cBorder));
        b.setBackground(s);
        return b;
    }

    private Button dangerButton(String text) {
        Button b = baseButton(text);
        b.setTextColor(cRed);
        StateListDrawable s = new StateListDrawable();
        s.addState(new int[]{android.R.attr.state_pressed},
                grad(Color.argb(70, 200, 45, 55), Color.argb(70, 200, 45, 55), 16, cRed));
        s.addState(new int[]{},
                grad(Color.argb(28, 200, 45, 55), Color.argb(28, 200, 45, 55), 16, cRed));
        b.setBackground(s);
        return b;
    }

    private EditText input(String value, String hint, boolean numeric, boolean password) {
        EditText e = new EditText(this);
        e.setText(value);
        e.setHint(hint);
        e.setSingleLine(true);
        e.setTextSize(16);
        e.setTextColor(cText);
        e.setHintTextColor(cMuted);
        e.setPadding(dp(14), dp(12), dp(14), dp(12));
        e.setBackground(grad(cInput, cInput, 14, cBorder));
        if (numeric) {
            e.setInputType(InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_FLAG_DECIMAL);
        } else if (password) {
            e.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD);
        } else {
            e.setInputType(InputType.TYPE_CLASS_TEXT);
        }
        e.setLayoutParams(lpMargin(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT, 0, 4));
        return e;
    }

    private ScrollView screen(LinearLayout content) {
        content.setOrientation(LinearLayout.VERTICAL);
        content.setPadding(dp(18), dp(14), dp(18), dp(18));
        ScrollView sv = new ScrollView(this);
        sv.setFillViewport(true);
        sv.addView(content);
        sv.setLayoutParams(new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        return sv;
    }

    private void buildUI() {
        // Preserva o que foi digitado na configuração ao trocar de tema.
        String keepStart = inStart != null ? inStart.getText().toString() : null;
        String keepTarget = inTarget != null ? inTarget.getText().toString() : null;
        String keepLoss = inLoss != null ? inLoss.getText().toString() : null;

        applyPalette();

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackground(grad(cBgTop, cBgBottom, 0, 0));

        root.addView(buildHeader());

        FrameLayout content = new FrameLayout(this);
        content.setLayoutParams(new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        screens[0] = buildHome(keepStart, keepTarget, keepLoss);
        screens[1] = buildChartScreen();
        screens[2] = buildTradeScreen();
        screens[3] = buildSettings();
        for (View s : screens) content.addView(s);
        root.addView(content);

        View divider = new View(this);
        divider.setBackgroundColor(cBorder);
        divider.setLayoutParams(lp(ViewGroup.LayoutParams.MATCH_PARENT, Math.max(1, dp(1))));
        root.addView(divider);
        root.addView(buildBottomNav());

        setContentView(root);
        showTab(currentTab);
        updateApiHints();
        refresh(lastNote);
    }

    private View buildHeader() {
        LinearLayout h = new LinearLayout(this);
        h.setOrientation(LinearLayout.HORIZONTAL);
        h.setGravity(Gravity.CENTER_VERTICAL);
        h.setPadding(dp(18), dp(14), dp(18), dp(8));

        ImageView logo = new ImageView(this);
        int logoId = getResources().getIdentifier("logo", "drawable", getPackageName());
        if (logoId != 0) logo.setImageResource(logoId);
        logo.setContentDescription("Logo do Binance Trading Bot");
        logo.setScaleType(ImageView.ScaleType.CENTER_CROP);
        logo.setClipToOutline(true);
        logo.setOutlineProvider(new ViewOutlineProvider() {
            @Override public void getOutline(View v, Outline o) {
                o.setRoundRect(0, 0, v.getWidth(), v.getHeight(), dp(14));
            }
        });
        logo.setElevation(dp(6));
        LinearLayout.LayoutParams logoLp = lp(dp(56), dp(56));
        logoLp.rightMargin = dp(14);
        logo.setLayoutParams(logoLp);
        h.addView(logo);

        LinearLayout titles = new LinearLayout(this);
        titles.setOrientation(LinearLayout.VERTICAL);
        titles.setLayoutParams(new LinearLayout.LayoutParams(0,
                ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        titles.addView(tv("Binance Trading Bot", 20, cText, true));
        titles.addView(tv("Paper · preços reais · sem ordem real", 12.5f, cMuted, false));
        TextView chip = tv("PAPER", 11, cEmerald, true);
        chip.setLetterSpacing(0.18f);
        chip.setPadding(dp(10), dp(3), dp(10), dp(3));
        chip.setBackground(grad(Color.argb(36, 16, 185, 129),
                Color.argb(36, 16, 185, 129), 999, Color.argb(120, 16, 185, 129)));
        LinearLayout.LayoutParams chipLp = lp(ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT);
        chipLp.topMargin = dp(5);
        chip.setLayoutParams(chipLp);
        titles.addView(chip);
        h.addView(titles);

        Button themeBtn = secondaryButton(nightTheme ? "☀ Dia" : "☾ Noite");
        themeBtn.setTextSize(13);
        themeBtn.setPadding(dp(14), dp(8), dp(14), dp(8));
        themeBtn.setLayoutParams(lp(ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT));
        themeBtn.setOnClickListener(v -> setTheme(!nightTheme));
        h.addView(themeBtn);
        return h;
    }

    private View buildBottomNav() {
        LinearLayout nav = new LinearLayout(this);
        nav.setOrientation(LinearLayout.HORIZONTAL);
        nav.setPadding(dp(10), dp(8), dp(10), dp(10));
        nav.setBackground(grad(cCardTop, cBgBottom, 0, 0));
        nav.setElevation(dp(10));
        for (int i = 0; i < 4; i++) {
            final int idx = i;
            Button b = new Button(this);
            b.setText(TAB_ICONS[i] + "\n" + TAB_LABELS[i]);
            b.setAllCaps(false);
            b.setTextSize(12);
            b.setGravity(Gravity.CENTER);
            b.setPadding(dp(4), dp(8), dp(4), dp(8));
            b.setStateListAnimator(null);
            b.setContentDescription(TAB_LABELS[i]);
            LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(0,
                    ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
            p.leftMargin = dp(3);
            p.rightMargin = dp(3);
            b.setLayoutParams(p);
            b.setOnClickListener(v -> showTab(idx));
            navBtns[i] = b;
            nav.addView(b);
        }
        return nav;
    }

    private void showTab(int idx) {
        currentTab = idx;
        for (int i = 0; i < 4; i++) {
            if (screens[i] != null) screens[i].setVisibility(i == idx ? View.VISIBLE : View.GONE);
            if (navBtns[i] == null) continue;
            if (i == idx) {
                navBtns[i].setTextColor(cEmerald);
                navBtns[i].setTypeface(Typeface.DEFAULT_BOLD);
                navBtns[i].setBackground(grad(Color.argb(40, 16, 185, 129),
                        Color.argb(18, 16, 185, 129), 16, Color.argb(110, 16, 185, 129)));
                navBtns[i].setElevation(dp(4));
            } else {
                navBtns[i].setTextColor(cMuted);
                navBtns[i].setTypeface(Typeface.DEFAULT);
                navBtns[i].setBackgroundColor(Color.TRANSPARENT);
                navBtns[i].setElevation(0);
            }
        }
    }

    // ----------------------------------------------------------------- telas
    private View buildHome(String keepStart, String keepTarget, String keepLoss) {
        LinearLayout col = new LinearLayout(this);

        LinearLayout hero = card();
        TextView heroLabel = tv("EQUITY PAPER", 12, cMuted, true);
        heroLabel.setLetterSpacing(0.18f);
        hero.addView(heroLabel);
        equityTv = tv("—", 34, cText, true);
        hero.addView(equityTv);
        pnlTv = tv("", 16, cMuted, true);
        hero.addView(pnlTv);
        progressBar = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
        progressBar.setMax(100);
        progressBar.setProgressTintList(ColorStateList.valueOf(cEmerald));
        progressBar.setProgressBackgroundTintList(ColorStateList.valueOf(cBorder));
        progressBar.setLayoutParams(lpMargin(ViewGroup.LayoutParams.MATCH_PARENT, dp(10), 12, 8));
        hero.addView(progressBar);
        metaTv = tv("", 14, cMuted, false);
        hero.addView(metaTv);
        col.addView(hero);

        LinearLayout chartCard = card();
        chartCard.addView(cardTitle("Gráfico ao vivo · BTC/USDT"));
        miniChart = new ChartView();
        miniChart.setLayoutParams(lp(ViewGroup.LayoutParams.MATCH_PARENT, dp(150)));
        chartCard.addView(miniChart);
        chartCard.addView(tv("Equity paper (esmeralda) · preço BTC (platina tracejado)",
                12, cMuted, false));
        col.addView(chartCard);

        LinearLayout now = card();
        now.addView(cardTitle("Operação (paper)"));
        statusHome = tv("", 15, cText, false);
        now.addView(statusHome);
        btnToggleHome = primaryButton(running ? "PAUSAR" : "INICIAR OPERAÇÃO");
        btnToggleHome.setTextSize(20);
        btnToggleHome.setPadding(dp(16), dp(18), dp(16), dp(18));
        btnToggleHome.setOnClickListener(v -> toggle());
        now.addView(btnToggleHome);
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        btnPauseHome = secondaryButton("PAUSAR");
        btnPauseHome.setOnClickListener(v -> { if (running) toggle(); });
        Button killHome = dangerButton("Parar e liquidar");
        killHome.setOnClickListener(v -> stopBot("Parado: posição paper liquidada."));
        for (Button b : new Button[]{btnPauseHome, killHome}) {
            LinearLayout.LayoutParams bp = new LinearLayout.LayoutParams(0,
                    ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
            bp.leftMargin = dp(3); bp.rightMargin = dp(3);
            b.setLayoutParams(bp);
            row.addView(b);
        }
        now.addView(row);
        col.addView(now);

        col.addView(buildApiCard());
        col.addView(buildConfigCard(keepStart, keepTarget, keepLoss));

        LinearLayout brain = card();
        brain.addView(cardTitle("Cérebro do bot"));
        signalHome = tv("", 15, cText, false);
        brain.addView(signalHome);
        col.addView(brain);

        return screen(col);
    }

    private View buildConfigCard(String keepStart, String keepTarget, String keepLoss) {
        LinearLayout cfg = card();
        cfg.addView(cardTitle("Valores editáveis"));
        cfg.addView(label("Valor de arrancada (USDT)"));
        inStart = input(keepStart != null ? keepStart : trimNum(startBal), "Ex.: 20", true, false);
        cfg.addView(inStart);
        cfg.addView(label("Valor objetivo (USDT)"));
        inTarget = input(keepTarget != null ? keepTarget : trimNum(target), "Ex.: 200", true, false);
        cfg.addView(inTarget);
        cfg.addView(label("Perda total máxima (USDT)"));
        inLoss = input(keepLoss != null ? keepLoss : trimNum(maxLoss), "Ex.: 5", true, false);
        cfg.addView(inLoss);
        Button apply = primaryButton("Aplicar e reiniciar paper");
        apply.setOnClickListener(v -> applyConfig());
        cfg.addView(apply);
        cfg.addView(tv("Valores configuráveis e salvos. Aplicar reinicia a "
                + "simulação a partir da arrancada.", 13, cMuted, false));
        return cfg;
    }

    private View buildApiCard() {
        LinearLayout api = card();
        api.addView(cardTitle("API Binance — Spot, sem saque"));
        apiHintTv = tv("", 13, cMuted, false);
        api.addView(apiHintTv);
        api.addView(label("API Key (Spot, sem permissão de saque)"));
        inKey = input("", "API Key", false, false);
        api.addView(inKey);
        api.addView(label("API Secret"));
        inSecret = input("", "API Secret", false, true);
        api.addView(inSecret);
        Button test = primaryButton("Salvar criptografado e testar conexão");
        test.setOnClickListener(v -> testConnection());
        api.addView(test);
        Button wipe = dangerButton("Apagar chaves salvas");
        wipe.setOnClickListener(v -> deleteSavedKeys());
        api.addView(wipe);
        api.addView(tv("Opcional para operar em paper. O teste faz apenas uma leitura "
                + "assinada da conta: nenhuma ordem real é enviada. Nunca informe "
                + "login/senha da Binance. Key e secret são criptografados com "
                + "AES/GCM (Android Keystore); o secret salvo nunca aparece na tela.",
                13, cMuted, false));
        return api;
    }

    private View buildChartScreen() {
        LinearLayout col = new LinearLayout(this);

        LinearLayout chartCard = card();
        chartCard.addView(cardTitle("Equity × preço (ao vivo)"));
        chart = new ChartView();
        chart.setLayoutParams(lp(ViewGroup.LayoutParams.MATCH_PARENT, dp(320)));
        chartCard.addView(chart);
        chartCard.addView(tv("Equity paper em esmeralda (vermelho se abaixo da arrancada); "
                + "preço do BTC/USDT em platina tracejado. Escalas independentes.",
                12, cMuted, false));
        col.addView(chartCard);

        LinearLayout stats = card();
        stats.addView(cardTitle("Indicadores"));
        statsTv = tv("Aguardando dados reais de mercado…", 15, cText, false);
        stats.addView(statsTv);
        col.addView(stats);

        LinearLayout brain = card();
        brain.addView(cardTitle("Sinal e decisão explicável"));
        signalFull = tv("", 15, cText, false);
        brain.addView(signalFull);
        col.addView(brain);

        return screen(col);
    }

    private View buildTradeScreen() {
        LinearLayout col = new LinearLayout(this);

        LinearLayout control = card();
        control.addView(cardTitle("Controle do bot (paper)"));
        operStatus = tv("", 15, cText, false);
        control.addView(operStatus);
        btnToggle = primaryButton(running ? "PAUSAR" : "INICIAR OPERAÇÃO");
        btnToggle.setTextSize(20);
        btnToggle.setPadding(dp(16), dp(18), dp(16), dp(18));
        btnToggle.setOnClickListener(v -> toggle());
        control.addView(btnToggle);
        btnPause = secondaryButton("PAUSAR");
        btnPause.setOnClickListener(v -> { if (running) toggle(); });
        control.addView(btnPause);
        Button kill = dangerButton("Kill switch — parar e liquidar paper");
        kill.setOnClickListener(v -> stopBot("Kill switch acionado: posição paper liquidada."));
        control.addView(kill);
        col.addView(control);

        LinearLayout pos = card();
        pos.addView(cardTitle("Posição paper"));
        posTv = tv("", 15, cText, false);
        pos.addView(posTv);
        col.addView(pos);

        LinearLayout rules = card();
        rules.addView(cardTitle("Como o bot decide"));
        rules.addView(tv(
                "• O bot compra/vende sozinho, somente em paper (simulação).\n"
                + "• Compra com score ≥ 30; vende com score ≤ −20, stop de −1,5% "
                + "ou realização de +3% na posição.\n"
                + "• Travas: para ao atingir o objetivo, a perda máxima ou "
                + "drawdown de 10% do pico.\n"
                + "• Taxa simulada de 0,1% por operação. Sem alavancagem e "
                + "sem ordem manual: não há botão de compra/venda.",
                14, cMuted, false));
        col.addView(rules);

        LinearLayout logCard = card();
        logCard.addView(cardTitle("Histórico"));
        logView = tv("", 13, cMuted, false);
        logCard.addView(logView);
        col.addView(logCard);

        return screen(col);
    }

    private View buildSettings() {
        LinearLayout col = new LinearLayout(this);

        LinearLayout theme = card();
        theme.addView(cardTitle("Tema"));
        LinearLayout seg = new LinearLayout(this);
        seg.setOrientation(LinearLayout.HORIZONTAL);
        Button nightBtn = nightTheme ? primaryButton("☾ Noite") : secondaryButton("☾ Noite");
        Button dayBtn = !nightTheme ? primaryButton("☀ Dia") : secondaryButton("☀ Dia");
        for (Button b : new Button[]{nightBtn, dayBtn}) {
            LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(0,
                    ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
            p.leftMargin = dp(3);
            p.rightMargin = dp(3);
            b.setLayoutParams(p);
        }
        nightBtn.setOnClickListener(v -> setTheme(true));
        dayBtn.setOnClickListener(v -> setTheme(false));
        seg.addView(nightBtn);
        seg.addView(dayBtn);
        theme.addView(seg);
        theme.addView(tv("Noite: grafite escuro. Dia: branco pérola. "
                + "A escolha fica salva no aparelho.", 13, cMuted, false));
        col.addView(theme);

        LinearLayout safety = card();
        safety.addView(cardTitle("Segurança"));
        safety.addView(tv(
                "• Somente paper: nenhuma ordem real é enviada.\n"
                + "• Sem alavancagem e sem ordem manual.\n"
                + "• Preços reais públicos; resultados simulados não são reais.\n"
                + "• Use chave Spot sem saque. Revogue a chave se desconfiar de vazamento.",
                14, cMuted, false));
        col.addView(safety);

        return screen(col);
    }

    // ---------------------------------------------------------------- estado
    private String trimNum(double v) {
        return v == Math.floor(v) ? String.valueOf((long) v) : String.valueOf(v);
    }

    private String fmt(double v) {
        return String.format(Locale.US, "%,.2f", v);
    }

    private double equity() {
        return cash + (inPosition ? qty * lastPrice : 0);
    }

    private void refresh(String note) {
        lastNote = note;
        if (equityTv == null) return;
        double eq = equity();
        double pnl = eq - startBal;
        double prog = target > startBal
                ? Math.max(0, Math.min(100, (eq - startBal) / (target - startBal) * 100)) : 0;

        equityTv.setText(fmt(eq) + " USDT");
        pnlTv.setText("PnL " + (pnl >= 0 ? "+" : "") + fmt(pnl) + " USDT ("
                + (pnl >= 0 ? "+" : "") + fmt(startBal == 0 ? 0 : pnl / startBal * 100) + "%)");
        pnlTv.setTextColor(pnl > 0 ? cEmerald : (pnl < 0 ? cRed : cMuted));
        progressBar.setProgress((int) Math.round(prog));
        metaTv.setText("Arrancada " + fmt(startBal) + " → objetivo " + fmt(target)
                + " USDT\n" + fmt(prog) + "% do caminho · faltam "
                + fmt(Math.max(0, target - eq)) + " USDT");

        statusHome.setText("BTC/USDT: " + (hasData ? fmt(lastPrice) + " USDT" : "aguardando dados…")
                + "\nBot: " + (running ? "ligado (paper)" : "parado")
                + "\nPosição: " + (inPosition ? "comprado (paper)" : "sem posição")
                + "\n" + note);

        String signalText = signalAction + " · score " + (signalScore > 0 ? "+" : "") + signalScore
                + "\n" + signalReasons;
        signalHome.setText(signalText);
        signalFull.setText(signalText);

        if (hasData) {
            double dd = peak > 0 ? Math.max(0, (peak - eq) / peak * 100) : 0;
            statsTv.setText("Preço BTC/USDT: " + fmt(lastPrice) + " USDT"
                    + "\nEMA 9: " + fmt(ema9) + " · EMA 21: " + fmt(ema21)
                    + " · EMA 50: " + fmt(ema50)
                    + "\nRSI (14): " + fmt(rsiVal)
                    + "\nSuporte: " + fmt(support) + " · Resistência: " + fmt(resistance)
                    + "\nPico da equity: " + fmt(peak) + " USDT · drawdown atual: "
                    + fmt(dd) + "%");
        }

        if (inPosition) {
            double posValue = qty * lastPrice;
            double posPnl = posValue - qty * entry;
            posTv.setText("Comprado (paper) em BTC/USDT"
                    + "\nEntrada: " + fmt(entry) + " USDT"
                    + "\nQuantidade: " + String.format(Locale.US, "%.8f", qty) + " BTC"
                    + "\nValor atual: " + fmt(posValue) + " USDT"
                    + "\nPnL da posição: " + (posPnl >= 0 ? "+" : "") + fmt(posPnl) + " USDT"
                    + "\nCaixa paper restante: " + fmt(cash) + " USDT");
        } else {
            posTv.setText("Sem posição.\nCaixa paper: " + fmt(cash) + " USDT");
        }

        operStatus.setText((running ? "Bot ligado — operando somente em paper."
                : "Bot parado.") + "\n" + note);
        String toggleText = running ? "PAUSAR" : "INICIAR OPERAÇÃO";
        btnToggle.setText(toggleText);
        btnToggleHome.setText(toggleText);
        if (btnPauseHome != null) {
            btnPauseHome.setEnabled(running);
            btnPauseHome.setAlpha(running ? 1f : 0.45f);
        }
        if (btnPause != null) {
            btnPause.setEnabled(running);
            btnPause.setAlpha(running ? 1f : 0.45f);
        }
        logView.setText(logBuf.length() == 0 ? "Sem eventos ainda." : logBuf.toString());
        if (chart != null) chart.invalidate();
        if (miniChart != null) miniChart.invalidate();
    }

    private void log(String s) {
        String time = new SimpleDateFormat("HH:mm:ss", Locale.US).format(new Date());
        logBuf.insert(0, time + " · " + s + "\n");
        if (logBuf.length() > 4000) logBuf.setLength(4000);
        if (logView != null) logView.setText(logBuf.toString());
    }

    // -------------------------------------------------------------- controles
    private Double parseOrNull(EditText e) {
        try {
            return Double.parseDouble(e.getText().toString().trim().replace(',', '.'));
        } catch (Exception ex) {
            return null;
        }
    }

    private void applyConfig() {
        Double s = parseOrNull(inStart);
        Double t = parseOrNull(inTarget);
        Double l = parseOrNull(inLoss);
        if (s == null || t == null || l == null || s < 1 || t <= s || l <= 0) {
            log("Configuração inválida: arrancada ≥ 1, objetivo maior que a "
                    + "arrancada e perda maior que zero.");
            refresh("Configuração inválida — nada foi alterado.");
            return;
        }
        startBal = s;
        target = t;
        maxLoss = Math.min(l, startBal * 0.99);
        prefs.edit().putFloat("start", (float) startBal)
                .putFloat("target", (float) target)
                .putFloat("loss", (float) maxLoss).apply();
        running = false;
        cash = startBal;
        qty = 0;
        entry = 0;
        inPosition = false;
        peak = startBal;
        equityHist.clear();
        priceHist.clear();
        log("Configuração aplicada: " + fmt(startBal) + " → " + fmt(target)
                + " USDT, perda máxima " + fmt(maxLoss) + " USDT (paper reiniciado).");
        refresh("Configuração salva. Paper reiniciado.");
    }

    private void toggle() {
        running = !running;
        log(running ? "Bot ligado (paper)." : "Bot pausado pelo usuário.");
        refresh(running ? "Operando (paper)…" : "Parado.");
        if (running) tick();
    }

    private void stopBot(String why) {
        if (inPosition && lastPrice > 0) {
            cash += qty * lastPrice * 0.999; // taxa simulada de 0,1%
            qty = 0;
            inPosition = false;
        }
        running = false;
        log(why);
        refresh(why);
    }

    // ---------------------------------------------------------------- mercado
    private void tick() {
        if (fetching) return;
        fetching = true;
        io.execute(() -> {
            try {
                String body = httpGet(KL, null);
                JSONArray arr = new JSONArray(body);
                List<Double> closes = new ArrayList<>();
                for (int i = 0; i < arr.length(); i++) {
                    closes.add(arr.getJSONArray(i).getDouble(4));
                }
                ui.post(() -> {
                    fetching = false;
                    onMarket(closes);
                    schedule();
                });
            } catch (Exception e) {
                ui.post(() -> {
                    fetching = false;
                    if (!hasData) {
                        signalReasons = "Sem dados de mercado no momento ("
                                + e.getMessage() + "). Tentando de novo…";
                    }
                    refresh(running ? "Operando (paper)…" : "Parado.");
                    schedule();
                });
            }
        });
    }

    private void schedule() {
        if (scheduled) return;
        scheduled = true;
        ui.postDelayed(() -> {
            scheduled = false;
            tick();
        }, 15000);
    }

    private void onMarket(List<Double> c) {
        if (c.isEmpty()) return;
        hasData = true;
        lastPrice = c.get(c.size() - 1);
        ema9 = ema(c, 9);
        ema21 = ema(c, 21);
        ema50 = ema(c, 50);
        rsiVal = rsi(c, 14);
        support = Double.MAX_VALUE;
        resistance = 0;
        for (int i = Math.max(0, c.size() - 60); i < c.size(); i++) {
            support = Math.min(support, c.get(i));
            resistance = Math.max(resistance, c.get(i));
        }

        int score = 0;
        StringBuilder why = new StringBuilder();
        if (ema9 > ema21) { score += 25; why.append("• EMA 9 acima da EMA 21: tendência curta de alta (+25)\n"); }
        else { score -= 25; why.append("• EMA 9 abaixo da EMA 21: tendência curta de baixa (−25)\n"); }
        if (lastPrice > ema50) { score += 20; why.append("• Preço acima da EMA 50: viés de alta (+20)\n"); }
        else { score -= 20; why.append("• Preço abaixo da EMA 50: viés de baixa (−20)\n"); }
        if (rsiVal > 55 && rsiVal < 75) { score += 20; why.append("• RSI forte, sem exaustão (+20)\n"); }
        else if (rsiVal >= 80) { score -= 25; why.append("• RSI esticado: risco de correção (−25)\n"); }
        else if (rsiVal < 45) { score -= 15; why.append("• RSI fraco: sem força compradora (−15)\n"); }
        else { why.append("• RSI neutro (0)\n"); }
        double range = Math.max(1, resistance - support);
        if (lastPrice < support + range * 0.25) {
            score += 15;
            why.append("• Perto do suporte de ").append(fmt(support)).append(" (+15)\n");
        }
        if (lastPrice > resistance - range * 0.08) {
            score -= 20;
            why.append("• Colado na resistência de ").append(fmt(resistance)).append(" (−20)\n");
        }
        signalScore = score;
        signalReasons = why.toString().trim();
        if (!inPosition && score >= 30) signalAction = "COMPRAR (paper)";
        else if (inPosition && score <= -20) signalAction = "VENDER (paper)";
        else if (score <= -30) signalAction = "VENDER / EVITAR";
        else signalAction = "AGUARDAR";

        double eq = equity();
        peak = Math.max(peak, eq);

        if (running) {
            // Travas primeiro: meta, perda total e drawdown.
            if (eq >= target) {
                stopBot("Meta atingida: " + fmt(eq) + " USDT. Bot parou.");
            } else if (eq <= startBal - maxLoss) {
                stopBot("Trava de perda acionada: " + fmt(eq) + " USDT. Bot parou.");
            } else if (peak > 0 && eq <= peak * 0.90) {
                stopBot("Trava de drawdown (10% do pico) acionada. Bot parou.");
            } else if (!inPosition && score >= 30) {
                qty = cash * 0.98 * 0.999 / lastPrice; // 98% do caixa, taxa simulada 0,1%
                entry = lastPrice;
                cash = cash * 0.02;
                inPosition = true;
                log("COMPRA paper @ " + fmt(lastPrice) + " USDT (score " + score + ")");
            } else if (inPosition && (score <= -20
                    || lastPrice <= entry * 0.985 || lastPrice >= entry * 1.03)) {
                cash += qty * lastPrice * 0.999;
                qty = 0;
                inPosition = false;
                log("VENDA paper @ " + fmt(lastPrice) + " USDT (score " + score + ")");
            }
        }

        equityHist.add(equity());
        priceHist.add(lastPrice);
        if (equityHist.size() > 120) {
            equityHist.remove(0);
            priceHist.remove(0);
        }
        refresh(running ? "Operando (paper)…" : "Parado.");
    }

    private double ema(List<Double> c, int p) {
        double k = 2.0 / (p + 1), e = c.get(0);
        for (double v : c) e = v * k + e * (1 - k);
        return e;
    }

    private double rsi(List<Double> c, int p) {
        if (c.size() <= p) return 50;
        double g = 0, l = 0;
        for (int i = c.size() - p; i < c.size(); i++) {
            double d = c.get(i) - c.get(i - 1);
            if (d > 0) g += d; else l -= d;
        }
        if (l == 0) return 100;
        return 100 - 100 / (1 + (g / p) / (l / p));
    }

    // ------------------------------------------------- API: Keystore AES/GCM
    private SecretKey keystoreKey() throws Exception {
        KeyStore ks = KeyStore.getInstance("AndroidKeyStore");
        ks.load(null);
        if (ks.containsAlias(KEY_ALIAS)) {
            return ((KeyStore.SecretKeyEntry) ks.getEntry(KEY_ALIAS, null)).getSecretKey();
        }
        KeyGenerator gen = KeyGenerator.getInstance(
                KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
        gen.init(new KeyGenParameterSpec.Builder(KEY_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build());
        return gen.generateKey();
    }

    private String encrypt(String plain) throws Exception {
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.ENCRYPT_MODE, keystoreKey());
        byte[] iv = cipher.getIV();
        byte[] ct = cipher.doFinal(plain.getBytes(StandardCharsets.UTF_8));
        return Base64.encodeToString(iv, Base64.NO_WRAP) + ":"
                + Base64.encodeToString(ct, Base64.NO_WRAP);
    }

    private String decrypt(String stored) throws Exception {
        String[] parts = stored.split(":", 2);
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.DECRYPT_MODE, keystoreKey(),
                new GCMParameterSpec(128, Base64.decode(parts[0], Base64.NO_WRAP)));
        return new String(cipher.doFinal(Base64.decode(parts[1], Base64.NO_WRAP)),
                StandardCharsets.UTF_8);
    }

    private void saveKeysEncrypted(String key, String secret) throws Exception {
        prefs.edit()
                .putString("enc_key", encrypt(key))
                .putString("enc_secret", encrypt(secret))
                .remove("key").remove("secret") // nunca texto puro
                .apply();
    }

    private boolean hasSavedKeys() {
        return prefs.contains("enc_key") && prefs.contains("enc_secret");
    }

    private String[] loadSavedKeys() {
        if (!hasSavedKeys()) return null;
        try {
            return new String[]{
                    decrypt(prefs.getString("enc_key", "")),
                    decrypt(prefs.getString("enc_secret", ""))};
        } catch (Exception e) {
            prefs.edit().remove("enc_key").remove("enc_secret").apply();
            log("Chaves salvas ilegíveis foram apagadas. Cadastre de novo.");
            return null;
        }
    }

    /** Versões antigas guardavam key/secret em texto puro: migra e apaga. */
    private void migrateLegacyPlaintextKeys() {
        if (!prefs.contains("key") && !prefs.contains("secret")) return;
        String key = prefs.getString("key", "");
        String secret = prefs.getString("secret", "");
        try {
            if (!hasSavedKeys() && key != null && secret != null
                    && !key.isEmpty() && !secret.isEmpty()) {
                saveKeysEncrypted(key, secret);
                log("Chaves antigas migradas para armazenamento criptografado (Keystore).");
            }
        } catch (Exception e) {
            log("Não foi possível migrar as chaves antigas; texto puro apagado.");
        } finally {
            prefs.edit().remove("key").remove("secret").apply();
        }
    }

    private void updateApiHints() {
        if (apiHintTv == null) return;
        if (hasSavedKeys()) {
            apiHintTv.setText("Chaves salvas e criptografadas neste aparelho. "
                    + "Deixe os campos vazios para testar com elas, ou preencha "
                    + "os dois para substituir.");
            inKey.setHint("API Key salva (criptografada)");
            inSecret.setHint("API Secret salvo (criptografado)");
        } else {
            apiHintTv.setText("Nenhuma chave salva neste aparelho.");
            inKey.setHint("API Key");
            inSecret.setHint("API Secret");
        }
    }

    private void deleteSavedKeys() {
        prefs.edit().remove("enc_key").remove("enc_secret")
                .remove("key").remove("secret").apply();
        try {
            KeyStore ks = KeyStore.getInstance("AndroidKeyStore");
            ks.load(null);
            if (ks.containsAlias(KEY_ALIAS)) ks.deleteEntry(KEY_ALIAS);
        } catch (Exception ignored) {
            // As cópias cifradas já foram removidas das preferências.
        }
        inKey.setText("");
        inSecret.setText("");
        updateApiHints();
        log("Chaves salvas apagadas deste aparelho.");
        refresh(lastNote);
    }

    /** Somente leitura assinada da conta. Nenhuma ordem real é enviada. */
    private void testConnection() {
        String typedKey = inKey.getText().toString().trim();
        String typedSecret = inSecret.getText().toString().trim();
        final String key;
        final String secret;
        if (!typedKey.isEmpty() && !typedSecret.isEmpty()) {
            try {
                saveKeysEncrypted(typedKey, typedSecret);
            } catch (Exception e) {
                log("Falha ao criptografar as chaves: " + e.getMessage());
                return;
            }
            inKey.setText("");
            inSecret.setText(""); // secret nunca fica exibido
            updateApiHints();
            key = typedKey;
            secret = typedSecret;
            log("Chaves salvas criptografadas (AES/GCM, Android Keystore).");
        } else if (!typedKey.isEmpty() || !typedSecret.isEmpty()) {
            log("Preencha API Key e Secret, ou deixe os dois vazios para usar as chaves salvas.");
            return;
        } else {
            String[] saved = loadSavedKeys();
            if (saved == null) {
                log("Nenhuma chave salva: preencha API Key e Secret.");
                return;
            }
            key = saved[0];
            secret = saved[1];
        }
        io.execute(() -> {
            try {
                String q = "timestamp=" + System.currentTimeMillis();
                Mac mac = Mac.getInstance("HmacSHA256");
                mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
                byte[] h = mac.doFinal(q.getBytes(StandardCharsets.UTF_8));
                StringBuilder sig = new StringBuilder();
                for (byte bb : h) sig.append(String.format(Locale.US, "%02x", bb));
                String body = httpGet(
                        "https://api.binance.com/api/v3/account?" + q + "&signature=" + sig, key);
                ui.post(() -> {
                    log("Conexão OK (somente leitura). Conta respondeu " + body.length()
                            + " bytes. Nenhuma ordem enviada.");
                    refresh(lastNote);
                });
            } catch (Exception e) {
                ui.post(() -> {
                    log("Teste de conexão falhou: " + e.getMessage());
                    refresh(lastNote);
                });
            }
        });
    }

    private String httpGet(String url, String apiKey) throws Exception {
        HttpURLConnection conn = (HttpURLConnection) new URL(url).openConnection();
        conn.setConnectTimeout(10000);
        conn.setReadTimeout(10000);
        if (apiKey != null) conn.setRequestProperty("X-MBX-APIKEY", apiKey);
        int code = conn.getResponseCode();
        java.io.InputStream stream = code >= 400 ? conn.getErrorStream() : conn.getInputStream();
        StringBuilder sb = new StringBuilder();
        if (stream != null) {
            BufferedReader r = new BufferedReader(
                    new InputStreamReader(stream, StandardCharsets.UTF_8));
            String line;
            while ((line = r.readLine()) != null) sb.append(line);
        }
        if (code >= 400) throw new Exception("HTTP " + code + " " + sb);
        return sb.toString();
    }

    // ---------------------------------------------------------------- gráfico
    class ChartView extends View {
        ChartView() { super(MainActivity.this); }

        @Override protected void onDraw(Canvas cv) {
            super.onDraw(cv);
            float padL = dp(10), padR = dp(10), padT = dp(22), padB = dp(16);
            float w = getWidth() - padL - padR;
            float h = getHeight() - padT - padB;

            Paint grid = new Paint(Paint.ANTI_ALIAS_FLAG);
            grid.setColor(cBorder);
            grid.setStrokeWidth(1);
            for (int i = 0; i <= 3; i++) {
                float y = padT + h * i / 3f;
                cv.drawLine(padL, y, padL + w, y, grid);
                float x = padL + w * i / 3f;
                cv.drawLine(x, padT, x, padT + h, grid);
            }

            Paint text = new Paint(Paint.ANTI_ALIAS_FLAG);
            text.setColor(cMuted);
            text.setTextSize(dp(11));
            if (equityHist.size() < 2) {
                text.setTextAlign(Paint.Align.CENTER);
                cv.drawText("Aguardando dados reais de mercado…",
                        getWidth() / 2f, getHeight() / 2f, text);
                return;
            }

            drawSeries(cv, priceHist, cPlatinum, true, false, padL, padT, w, h);
            boolean up = equityHist.get(equityHist.size() - 1) >= startBal;
            int eqColor = up ? cEmerald : cRed;
            drawSeries(cv, equityHist, eqColor, false, true, padL, padT, w, h);

            double mn = Double.MAX_VALUE, mx = -Double.MAX_VALUE;
            for (double v : equityHist) { mn = Math.min(mn, v); mx = Math.max(mx, v); }
            text.setTextAlign(Paint.Align.LEFT);
            cv.drawText("máx " + fmt(mx), padL, dp(14), text);
            cv.drawText("mín " + fmt(mn), padL, getHeight() - dp(3), text);
        }

        private void drawSeries(Canvas cv, List<Double> data, int color,
                                boolean dashed, boolean fill,
                                float padL, float padT, float w, float h) {
            if (data.size() < 2) return;
            double mn = Double.MAX_VALUE, mx = -Double.MAX_VALUE;
            for (double v : data) { mn = Math.min(mn, v); mx = Math.max(mx, v); }
            if (mx - mn < 1e-9) { mx += 1; mn -= 1; }
            Path path = new Path();
            float lastX = 0, lastY = 0, prevX = 0, prevY = 0;
            for (int i = 0; i < data.size(); i++) {
                float x = padL + w * i / (data.size() - 1);
                float y = (float) (padT + h - (data.get(i) - mn) / (mx - mn) * h);
                if (i == 0) {
                    path.moveTo(x, y);
                } else if (i == data.size() - 1) {
                    path.quadTo(prevX, prevY, x, y);
                } else {
                    path.quadTo(prevX, prevY, (prevX + x) / 2f, (prevY + y) / 2f);
                }
                prevX = x; prevY = y;
                lastX = x;
                lastY = y;
            }
            if (fill) {
                Path area = new Path(path);
                area.lineTo(lastX, padT + h);
                area.lineTo(padL, padT + h);
                area.close();
                Paint fillPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
                fillPaint.setShader(new LinearGradient(0, padT, 0, padT + h,
                        Color.argb(90, Color.red(color), Color.green(color), Color.blue(color)),
                        Color.argb(0, Color.red(color), Color.green(color), Color.blue(color)),
                        Shader.TileMode.CLAMP));
                cv.drawPath(area, fillPaint);
            }
            Paint line = new Paint(Paint.ANTI_ALIAS_FLAG);
            line.setColor(color);
            line.setStrokeWidth(dp(2.5f));
            line.setStyle(Paint.Style.STROKE);
            line.setStrokeJoin(Paint.Join.ROUND);
            line.setStrokeCap(Paint.Cap.ROUND);
            if (dashed) line.setPathEffect(new DashPathEffect(new float[]{dp(6), dp(5)}, 0));
            cv.drawPath(path, line);

            if (fill) {
                double phase = (Math.sin(System.currentTimeMillis() / 280.0) + 1) / 2;
                Paint ring = new Paint(Paint.ANTI_ALIAS_FLAG);
                ring.setStyle(Paint.Style.STROKE);
                ring.setStrokeWidth(dp(1.5f));
                ring.setColor(Color.argb((int) (170 * (1 - phase) + 40),
                        Color.red(color), Color.green(color), Color.blue(color)));
                cv.drawCircle(lastX, lastY, (float) (dp(7) + dp(6) * phase), ring);
                postInvalidateDelayed(80);
            }
            Paint dot = new Paint(Paint.ANTI_ALIAS_FLAG);
            dot.setColor(color);
            cv.drawCircle(lastX, lastY, dp(4), dot);
            dot.setStyle(Paint.Style.STROKE);
            dot.setStrokeWidth(dp(1.5f));
            dot.setColor(cCardTop);
            cv.drawCircle(lastX, lastY, dp(4), dot);
        }
    }
}

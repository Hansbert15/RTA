/*
 * Versuch V4: Zeitdiskreter PIDT1-Regler (Tustin, TA = 2 ms)
 * Parameter (Kap. 1.2): K = 0.07, TN = 0.132, TV = 0.024, T = 0.001
 *
 * Zerlegt in P-, I- und DT1-Teilregler fuer:
 *   - Einfaches Umschalten P <-> PIDT1
 *   - Skalierung des I-Anteils
 *   - Anti-Windup (Clamping von u_I)
 *   - Optionales PT1-Fuehrungsgroessenfilter (1 / (0.1*s + 1))
 */

#define U_MIN      (-1.0f)   /* ggf. im Labor-Template an PWM-Skala anpassen (z.B. -100.0f) */
#define U_MAX      ( 1.0f)
#define I_SCALE    (1000.0f) /* interne Skalierung des I-Anteils gegen Ausloeschung */

/* Tustin-Koeffizienten fuer TA = 0.002 s */
#define KP_VAL     (0.07f)
#define KI_TUSTIN  (0.000530303f) /* K * TA / (2 * TN) = 0.07*0.002 / (2*0.132) */
#define KD_TUSTIN  (0.84f)        /* 2*K*TV / (2*T + TA) = 0.00336 / 0.004; (TA-2T)=0 */

/* PT1-Fuehrungsgroessenfilter F_F(s) = 1 / (0.1*s + 1), TA = 0.002 s */
#define FF_A1      (0.980198f)    /* (2*TF - TA) / (2*TF + TA) = 198 / 202 */
#define FF_B0      (0.009901f)    /* TA / (2*TF + TA)          =   2 / 202 */

/* Statische Zustaende (bleiben zwischen Abtastschritten erhalten) */
static float e_alt        = 0.0f;
static float u_I_scaled   = 0.0f;
static float w_alt        = 0.0f;
static float w_filt_alt   = 0.0f;

static float clampf(float val, float min_val, float max_val) {
    if (val > max_val) return max_val;
    if (val < min_val) return min_val;
    return val;
}

/* Optional: PT1-Fuehrungsgroessenfilter (Kap. 2.7) */
float pt1_vorfilter(float w) {
    float w_filt = FF_A1 * w_filt_alt + FF_B0 * (w + w_alt);
    w_alt      = w;
    w_filt_alt = w_filt;
    return w_filt;
}

/*
 * Hauptfunktion des PIDT1-Reglers (zyklisch alle TA = 2 ms aufrufen)
 * Eingang:  w (Sollwinkel in Grad), y (Istwinkel in Grad)
 * Flags:    use_vorfilter (0/1), use_anti_windup (0/1)
 * Ausgang:  Stellgroesse u (begrenzt auf [U_MIN, U_MAX])
 */
float pidt1_regler(float w, float y, int use_vorfilter, int use_anti_windup) {
    float w_eff = use_vorfilter ? pt1_vorfilter(w) : w;
    float e     = w_eff - y;

    /* 1. P-Anteil */
    float u_P = KP_VAL * e;

    /* 2. I-Anteil (skaliert gegen Ausloeschung kleiner Werte) */
    u_I_scaled += (KI_TUSTIN * I_SCALE) * (e + e_alt);

    if (use_anti_windup) {
        u_I_scaled = clampf(u_I_scaled, U_MIN * I_SCALE, U_MAX * I_SCALE);
    }
    float u_I = u_I_scaled / I_SCALE;

    /* 3. DT1-Anteil (vereinfacht sich exakt wegen TA == 2*T) */
    float u_DT1 = KD_TUSTIN * (e - e_alt);

    /* Alten Fehler fuer naechsten Schritt sichern */
    e_alt = e;

    /* Summe der Teilregler + Stellgroessenbegrenzung */
    float u = u_P + u_I + u_DT1;
    return clampf(u, U_MIN, U_MAX);
}

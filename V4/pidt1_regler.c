/*
 * Versuch V4: Zeitdiskreter PIDT1-Regler (Tustin, TA = 2 ms)
 * Parameter: K = 0.07, TN = 0.132, TV = 0.024, T = 0.001
 * Einfacher Aufbau wie in der Kurzanleitung (xe / xealt1, xa / xaalt1)
 */

// Alte Werte (bleiben zwischen den Abtastschritten erhalten)
float xealt1   = 0;
float xa_Ialt1 = 0;

// Alte Werte fuer optionales PT1-Fuehrungsgroessenfilter (Kap. 2.7)
float walt1  = 0;
float wfalt1 = 0;

float pidt1_regler(float w, float y)
{
    float wf, xe;
    float xa_P, xa_I, xa_DT1, xa;

    // --- Optional: PT1-Fuehrungsgroessenfilter 1 / (0.1*s + 1) ---
    // Ohne Filter einfach: wf = w;
    wf = 0.980198 * wfalt1 + 0.009901 * (w + walt1);
    walt1  = w;
    wfalt1 = wf;

    // Eingang des Reglers (Regelabweichung)
    xe = wf - y;

    // 1. P-Anteil
    xa_P = 0.07 * xe;

    // 2. I-Anteil (mal 1000 skaliert gegen Ausloeschung kleiner Werte)
    xa_I = xa_Ialt1 + 0.5303 * (xe + xealt1);

    // Anti-Windup: I-Anteil begrenzen (entspricht +-1.0 vor Skalierung)
    if (xa_I >  1000.0) xa_I =  1000.0;
    if (xa_I < -1000.0) xa_I = -1000.0;

    // 3. DT1-Anteil (vereinfacht sich exakt wegen TA = 2*T)
    xa_DT1 = 0.84 * (xe - xealt1);

    // Alte Werte fuer den naechsten Abtastschritt sichern
    xealt1   = xe;
    xa_Ialt1 = xa_I;

    // Teilregler aufsummieren (I-Anteil wieder durch 1000 teilen)
    xa = xa_P + (xa_I / 1000.0) + xa_DT1;

    // Stellgroessenbegrenzung (+-100% PWM -> ggf. an Labor-Skala anpassen)
    if (xa >  1.0) xa =  1.0;
    if (xa < -1.0) xa = -1.0;

    return xa;
}

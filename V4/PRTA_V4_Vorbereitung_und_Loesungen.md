# Versuch V4: DK-Regler auf Mikrocontroller — Vorbereitung, Algorithmen & Fragen

## 1. Gegebene Parameter (Kap. 1.2)
- Kontinuierlicher PIDT1-Regler (für alle Gruppen): $K = 0{,}07$, $T_N = 0{,}132\,\text{s}$, $T_V = 0{,}024\,\text{s}$, $T = 0{,}001\,\text{s}$
- Abtastzeit: $T_A = 2\,\text{ms} = 0{,}002\,\text{s}$
- Tustin-Transformation:
  $$s \mathrel{\widehat{=}} \frac{2}{T_A}\cdot\frac{z-1}{z+1} = 1000\cdot\frac{z-1}{z+1}$$

---

## 2. Zeitdiskrete Algorithmen (Kap. 1.3 — Zerlegung in P, I, DT1)

**Warum Zerlegung in P, I und DT1?**
1. Einfaches Umschalten zwischen P- und PIDT1-Regler.
2. Separate **Skalierung des I-Anteils** gegen Auslöschung kleiner Werte.
3. Sauberes **Anti-Windup** durch direkte Begrenzung von $u_I$ (ohne P- und D-Anteil zu verfälschen).

### P-Anteil
$$F_P(s) = K = 0{,}07 \implies u_{P,k} = 0{,}07 \cdot e_k$$

### I-Anteil
$$F_I(s) = \frac{K}{T_N s} \xrightarrow{\text{Tustin}} F_I(z) = \frac{K T_A}{2 T_N}\cdot\frac{1 + z^{-1}}{1 - z^{-1}} = 0{,}0005303\cdot\frac{1 + z^{-1}}{1 - z^{-1}}$$
$$u_{I,k} = u_{I,k-1} + 0{,}0005303 \cdot (e_k + e_{k-1})$$

### DT1-Anteil
$$F_{DT1}(s) = \frac{K T_V s}{T s + 1} \xrightarrow{\text{Tustin}} F_{DT1}(z) = \frac{2 K T_V (z - 1)}{(2T + T_A)z + (T_A - 2T)}$$
Wegen $T = 0{,}001\,\text{s}$ und $T_A = 0{,}002\,\text{s}$ gilt **$T_A - 2T = 0$** — der rekursive Term $u_{DT1,k-1}$ fällt exakt weg:
$$F_{DT1}(z) = \frac{0{,}00336}{0{,}004}(1 - z^{-1}) = 0{,}84 \cdot (1 - z^{-1})$$
$$u_{DT1,k} = 0{,}84 \cdot (e_k - e_{k-1})$$

### Gesamtausgang
$$u_k = u_{P,k} + u_{I,k} + u_{DT1,k} \quad \text{(begrenzt auf } [-1, +1] \text{ bzw. } \pm 100\,\%\text{ PWM)}$$

### Optional: PT1-Führungsgrößenfilter (Kap. 2.7, aus V3: $F_F(s) = \frac{1}{0{,}1s + 1}$)
$$F_F(z) = \frac{0{,}002(1 + z^{-1})}{0{,}202 - 0{,}198 z^{-1}} \implies w_{f,k} = 0{,}980198 \cdot w_{f,k-1} + 0{,}009901 \cdot (w_k + w_{k-1})$$

### MATLAB-Kontrolle (`c2d`)
```matlab
K = 0.07; TN = 0.132; TV = 0.024; T = 0.001; TA = 0.002;
FP_d   = c2d(tf(K, 1), TA, 'tustin');
FI_d   = c2d(tf(K, [TN 0]), TA, 'tustin');
FDT1_d = c2d(tf([K*TV 0], [T 1]), TA, 'tustin');
FF_d   = c2d(tf(1, [0.1 1]), TA, 'tustin');
```

---

## 3. C-Funktion für `main.c`
Vollständiger Code siehe [`pidt1_regler.c`](pidt1_regler.c).

---

## 4. Antworten zu den Laborfragen (Kap. 2.5 – 2.7 & Kap. 3)

### Kap. 2.5: P-Regler
- **$K_P = 0{,}01$ (aperiodisch):** Sehr große bleibende Regelabweichung, Klappe bleibt weit vor dem Sollwert stehen (wie in V3-Simulation). **Ursache:** Notlauffeder und Haft-/Gleitreibung wirken vor dem Streckenintegrator; bei kleinem $e$ reicht $u = K_P \cdot e$ nicht zum Weiterdrehen.
- **Erhöhung von $K_P$:** Bleibender Fehler sinkt, aber die Klappe beginnt stark zu schwingen / überschwingen / brummen (Grenzzyklus / Instabilität). **Ursache:** Pole wandern in die komplexe Ebene (geringe Dämpfung $D \ll 1$), dazu kommen Abtasttotzeit ($T_A$), Quantisierung und Stellgrößenbegrenzung.

### Kap. 2.6: PIDT1-Regler
- **Genauigkeit & Ursache:** Ohne Skalierung kann der I-Anteil bei kleinen Fehlern „einfrieren“ (bleibender Restfehler). **Ursache:** Der I-Faktor $0{,}0005303$ ist sehr klein; bei Festkomma-/Integer-Rechnung oder begrenzter Auflösung wird das Inkrement auf `0` abgeschnitten („Auslöschen von Werten“) + Haftreibung/ADC-Quantisierung.
- **Motor abgesteckt / Klappe blockiert:** Die Stellgröße läuft gegen den Anschlag, und nach Wiederanstecken schießt die Klappe stark über bzw. reagiert erst verzögert. **Ursache:** **Integrator-Windup** — der I-Anteil summiert die dauerhafte Regelabweichung unbegrenzt auf und muss erst wieder abgebaut werden.
- **Überschwingen & Ursache:** Starkes Überschwingen bei Sollwertsprüngen. **Ursache:** Die langsame Reglernullstelle $s_{N1} = -10\,\text{s}^{-1}$ wirkt im Führungspfad differenzierend (wie ein PD-Glied) + Windup-Effekt.

### Kap. 2.7: Optimierungen
1. **Skalierung des I-Anteils:** Intern z.B. mit Faktor `1000` (oder `float`/`double`) rechnen und erst bei der Addition zu `u` zurückskalieren, damit kleine Inkremente nicht ausgelöscht werden.
2. **Anti-Windup:** I-Anteil `u_I` direkt begrenzen (Clamping auf z.B. `[-1.0, +1.0]` bzw. `[-100, +100]` PWM) oder Integration stoppen, wenn `u` in Sättigung ist.
3. **Führungsgrößenfilter:** Zeitdiskretes PT1-Filter $\frac{1}{0{,}1s + 1}$ vor dem Regler kompensiert die Nullstelle $s_{N1} = -10\,\text{s}^{-1}$ und eliminiert das Überschwingen.

---

## 5. Antworten zu den Testfragen (Kap. 4)

1. **Kap. 1.3 (Vorbereitung):** Siehe Abschnitt 2 & [`pidt1_regler.c`](pidt1_regler.c).
2. **Tustinsche Formel:**
   $$s \mathrel{\widehat{=}} \frac{2}{T_A}\cdot\frac{z-1}{z+1}$$
   *(Entsteht durch Abbruch der Reihenentwicklung von $s = \frac{1}{T_A}\ln z$ nach dem ersten Glied.)*
3. **Zeitdiskrete Übertragungsfunktion für $F(s) = \frac{3}{5s + 1}$ mit Tustin und $T_A = 0{,}2$:**
   Mit $\frac{2}{T_A} = \frac{2}{0{,}2} = 10$ gilt $s = 10\frac{z-1}{z+1}$:
   $$F(z) = \frac{3}{5 \cdot 10\frac{z-1}{z+1} + 1} = \frac{3(z+1)}{50(z-1) + (z+1)} = \frac{3z + 3}{51z - 49} = \frac{3 + 3z^{-1}}{51 - 49z^{-1}}$$
4. **Rechenalgorithmus und Hochsprachenprogramm (C) für $F(z) = \frac{3 + 3z^{-1}}{51 - 49z^{-1}}$:**
   $$X_a(z)\cdot(51 - 49z^{-1}) = X_e(z)\cdot(3 + 3z^{-1}) \implies 51\,x_{a,k} - 49\,x_{a,k-1} = 3\,x_{e,k} + 3\,x_{e,k-1}$$
   $$x_{a,k} = \frac{3}{51}x_{e,k} + \frac{3}{51}x_{e,k-1} + \frac{49}{51}x_{a,k-1} \approx 0{,}05882\,x_{e,k} + 0{,}05882\,x_{e,k-1} + 0{,}96078\,x_{a,k-1}$$

   ```c
   float xe = 0.0f, xe_alt = 0.0f;
   float xa = 0.0f, xa_alt = 0.0f;

   while (1) {
       wait_timerinterrupt();                         // festes Zeitraster TA = 0.2 s
       xa_alt = xa;                                   // alte Werte sichern
       xe_alt = xe;
       input(&xe);                                    // aktuellen Eingang lesen
       xa = 0.05882f * xe + 0.05882f * xe_alt + 0.96078f * xa_alt;
       output(xa);                                    // Ausgang ausgeben
   }
   ```

---

## 6. Kurz-Checkliste im Labor (CodeBlocks / TivaDK)
- **Nie** auf USB-Stick arbeiten und **nie** „Save file as…“ in CodeBlocks nutzen!
- Projekt öffnen: `Desktop\Versuch Drosselklappe\V4_tivaDK-tmp\tivaDK.cbp` $\to$ `Sources\main.c`
- Kompilieren: Save $\to$ `Tools -> tivaDK make clean` $\to$ `Tools -> tivaDK make all` (Status `0`)
- Flashen: CoolTerm trennen! $\to$ `Tools -> tivaDK LMFlash` $\to$ 12 V anstecken $\to$ **RESET** drücken
- Monitor: `Tools -> tivaDK CoolTerm` $\to$ höchsten COM-Port wählen $\to$ `Connect`

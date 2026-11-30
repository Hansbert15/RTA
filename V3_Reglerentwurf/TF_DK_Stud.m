% VDO-Throttle Typ DKR-01 / Continental-Drosselklappe
% Bestimmung der Uebertragungsfunktion & Wurzelortskurven (Praktikum PRTA - Versuch V3)
% Ergaenzt um die offizielle Prof.-Loesung (TF_DK.m, Faktor 12 wegen PWM -> Spannung)
% sowie die Parameter und Mitschriften aus Versuch V2 und Versuch V3.

clear; close all; clc;

%% ========================================================================
%% 0. PARAMETERWAHL & MITSCHRIFTEN AUS VERSUCH V2 UND V3
%% ========================================================================
% 1) Messwerte und Modellparameter aus Versuch V2 (ausarbeitung_v2.pdf & EI7_V2.slx):
%    - Ankerkreis:      R_A = 2,5 Ohm (1/R_A = 0,4 A/V), T_el = 0,625 ms (L_A = 1,56 mH)
%    - Motorkonstante:  k_Mot = 0,027 Nm/A, Gegen-EMK: k_EMK = 0,030 Vs/rad
%    - Traegheitsmoment: J_ges ≈ J_Rotor = 7,2e-6 kg*m^2
%    - Getriebefaktor:  k_Gr = 1/i = 1/20 = 0,05, Umrechnung rad -> deg: 180/pi
%    - Notlauffeder:    phi_NLP = 7,5 deg, M_F(7,5 deg) = 0,015 Nm, M_F(90 deg) = 0,022 Nm
%    - Reibmoment:      M_R = 0,008 Nm (entgegen der Drehrichtung)
%
% 2) Offizielle Parameter der V3-Musterdateien (TF_DK.m / DK_V3.slx / DK_V3_PIDT1_Regler.slx):
%    - Ankerkreis:      1/R_A = 0,4 A/V (R_A = 2,5 Ohm), T_el = L_A/R_A = 0,0006 s
%    - Motor & EMK:     F2 = k_Mot = 0,03 Nm/A, F4 = k_EMK = 0,03 Vs/rad
%    - Mechanik:        J = 8e-6 kg*m^2 -> F3 = 1 / (8e-6 * s)
%    - Getriebe & PWM:  Im geregelten System (DK_V3_PIDT1_Regler.slx) gibt der Regler ein
%                       normiertes PWM-Tastverhaeltnis (-100% .. +100% -> Saturation [-1, +1])
%                       aus, das anschliessend mit der Batteriespannung (Batt = 12 V)
%                       multipliziert wird:
%                       -> Ohne Faktor 12 in F5: z_5 = [0.05 * 180/pi]      (Eingang F5/Strecke = U_Mot [V])
%                       -> Mit Faktor 12 in F5:  z_5 = [0.05 * 180/pi * 12] (Eingang Strecke = PWM [-1..+1], wie in TF_DK.m!)

MIT_PWM_FAKTOR_12 = false;   % false: Vorlage Kap. 2.3.2 (K_opt = 0.0695 bez. auf U_Mot)
                             % true:  Prof.-Loesung TF_DK.m (Faktor 12 in z_5 enthalten)

%% ========================================================================
%% 1. UEBERTRAGUNGSFUNKTION DER STRECKE (OHNE FEDER & REIBUNG)
%% ========================================================================
z_1 = [0.4];                 % Uebertragungsfunktion (TF) Anker (R, L) Spannung -> Strom
n_1 = [0.0006 1];
F1  = tf(z_1, n_1)

F2  = 0.03                   % TF (= Verstaerkung) Strom -> Moment

z_3 = [1];                   % TF Moment -> Beschleunigung -> Winkelgeschwindigkeit
n_3 = [8e-6 0];
F3  = tf(z_3, n_3)

F123 = F1 * F2 * F3          % Reihenschaltung der drei TF

F4  = 0.03                   % TF (= Verstaerkung) EMK

F1234 = feedback(F123, F4)   % Kreisstruktur (EMK im Rueckfuehrzweig)

if MIT_PWM_FAKTOR_12
    z_5 = [0.05 * 180/pi * 12]; % Winkelgeschwindigkeit -> Motorposition -> Klappenposition (inkl. Faktor 12 wegen PWM -> Spannung)
else
    z_5 = [0.05 * 180/pi];      % Winkelgeschwindigkeit -> Motorposition -> Klappenposition in Grad (ohne Faktor 12)
end
n_5 = [1 0];
F5  = tf(z_5, n_5)

F12345 = F1234 * F5          % Strecke, ohne Regler

fprintf('=== Polstellen der linearen Strecke F12345 ===\n');
disp(pole(F12345));


%% ========================================================================
%% 2. AUFGABE 2.3 / 2.3.1: REGELKREIS MIT P-REGLER (WURZELORTSKURVE)
%% ========================================================================
z_r_P = [1];                 % P-Regler (Reglerverstaerkung = 1)
n_r_P = [1];
Fr_P  = tf(z_r_P, n_r_P);

Fo_P  = F12345 * Fr_P;       % Offener Regelkreis mit P-Regler

% Optimale Reglerverstaerkung K_P am Verzweigungspunkt (Daempfung D = 1, s = -22.98 s^-1):
[r_P, k_P_vec] = rlocus(Fo_P, linspace(0, 0.2, 5000));
idx_branch_P = find(abs(imag(r_P(2,:))) > 1e-4, 1, 'first') - 1;
if isempty(idx_branch_P) || idx_branch_P < 1, idx_branch_P = 1; end
K_P_opt = k_P_vec(idx_branch_P);
s_P_opt = real(r_P(2, idx_branch_P));

fprintf('=== P-Regler Auslegung (WOK) ===\n');
fprintf('Optimale P-Verstaerkung (D = 1, schnellstes Einschwingen ohne Ueberschwingen):\n');
fprintf('  K_P,opt = %.4f  (Doppelpol bei s = %.2f s^-1)\n\n', K_P_opt, s_P_opt);

figure('Name', 'Wurzelortskurve P-Regler', 'Color', 'w');
rlocus(Fo_P);
grid on;
title('Wurzelortskurve des offenen Regelkreises mit P-Regler (Fo\_P)');


%% ========================================================================
%% 3. AUFGABE 2.3.2: PIDT1-REGLER (PARAMETER: K, T, TN, TV)
%% ========================================================================
% Vorgaben aus Anleitung Kap. 2.3.2 & Prof.-Loesung TF_DK.m:
%   t = T = 0.001 s (1.0 ms, Filterkoeffizient N = 1/T = 1000)
%   Nullstellen bei sN1 = -10 und sN2 = -30
%   -> Q  = 1/300
%   -> tn = T_N = 40/300 - 0.001 = 0.13233 s (gerundet 0.132 s)
%   -> tv = T_V = (1/300 - T*T_N)/T_N = 0.02419 s (gerundet 0.024 s)
t   = 0.001;
sN1 = -10;
sN2 = -30;
Q   = 1 / (sN1 * sN2);
tn  = (-(sN1 + sN2)) * Q - t; % 0.13233 s
tv  = (Q - t * tn) / tn;      % 0.02419 s

z_r = [t*tn + tn*tv, t + tn, 1];
n_r = [t*tn, tn, 0];

Fr  = tf(z_r, n_r)           % Regleruebertragungsfunktion PIDT1 (mit K = 1)
Fo  = F12345 * Fr            % Offener Regelkreis mit PIDT1-Regler

% Geeignete Reglerverstaerkung K aus der WOK (Daempfung D = 1 bei s = -16.4 s^-1):
% - Bezogen auf Motorspannung U_Mot (ohne Faktor 12 in F5): K_WOK = 0.0695 ≈ 0.07
% - Mit PWM-Gain Batt = 12 in Simulink (P + I/s + D*N/(1+N/s)) * (+-100%) * 12:
%   Im Praktikum untersucht: K = 0.07 (sanfter Stromverlauf, mit PT1-Vorfilter 1/(0.1s+1) nur 0.4 deg Ueberschwingen),
%   K = 0.13 (nur 0.2 deg Abweichung) und K = 1.0 (Abweichung < 0.01 deg, aber stark oszillierender Bremsstrom!).
K_WOK = 0.0695;

fprintf('=== PIDT1-Reglerparameter (Kap. 2.3.2) ===\n');
fprintf('  T   = %.5f s  (Filterkoeffizient N = 1/T = %.0f)\n', t, 1/t);
fprintf('  T_N = %.5f s  (in TF_DK.m gerundet: 0.132 s)\n', tn);
fprintf('  T_V = %.5f s  (in TF_DK.m gerundet: 0.024 s)\n', tv);
fprintf('  K_WOK = %.4f  (Pole bei s = -16.4 s^-1, D = 1)\n', K_WOK);
fprintf('Simulink PID-Block Parameter (Parallelform fuer beliebiges K, z.B. K = 0.07, 0.13 oder 1.0):\n');
fprintf('  P = K,  I = K / 0.132,  D = K * 0.024,  N = 1000\n');
fprintf('  Fuehrungsgroessenfilter vor Summierstelle: F_Filter(s) = 1 / (0.1*s + 1) (kompensiert s_N1 = -10)\n');

figure('Name', 'Wurzelortskurve PIDT1-Regler (Gesamt)', 'Color', 'w');
rlocus(Fo);
grid on;
title('Wurzelortskurve des offenen Regelkreises mit PIDT1-Regler (Fo)');

figure('Name', 'Wurzelortskurve PIDT1-Regler (Dominanter Bereich)', 'Color', 'w');
rlocus(Fo);
grid on;
xlim([-35 0]);
ylim([-12 12]);
title('Wurzelortskurve PIDT1-Regler (Ausschnitt nahe Ursprung)');

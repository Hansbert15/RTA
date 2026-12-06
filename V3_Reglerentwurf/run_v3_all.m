%% ========================================================================
%% PRAKTIKUM PRTA - VERSUCH V3: REGLERENTWURF DROSSELKLAPPE
%% Vollstaendiges Build-, Simulations- und Plot-Skript
%% Erzeugt Bilder im Unterordner images/ und aktualisiert DK_V3_PIDT1_Regler.slx
%% ========================================================================
clear; close all; clc;

script_dir = fileparts(mfilename('fullpath'));
if isempty(script_dir)
    script_dir = pwd;
end
cd(script_dir);

img_dir = fullfile(script_dir, 'images');
if ~exist(img_dir, 'dir')
    mkdir(img_dir);
end

% Design-Defaults fuer saubere weisse Plots & R2026a-Kompatibilitaet in R2025b
set_param(0, 'ErrorIfLoadNewModel', 'off');
set(groot, 'defaultTextColor', [0 0 0]);
set(groot, 'defaultAxesXColor', [0 0 0]);
set(groot, 'defaultAxesYColor', [0 0 0]);
set(groot, 'defaultAxesColor', [1 1 1]);
set(groot, 'defaultFigureColor', [1 1 1]);
set(groot, 'defaultLegendTextColor', [0 0 0]);

%% ========================================================================
%% 1. LINEARE STRECKE & WURZELORTSKURVEN (P-REGLER & PIDT1-REGLER)
%% ========================================================================
z_1 = [0.4];
n_1 = [0.0006 1];
F1  = tf(z_1, n_1);
F2  = 0.03;
z_3 = [1];
n_3 = [8e-6 0];
F3  = tf(z_3, n_3);
F123 = F1 * F2 * F3;
F4  = 0.03;
F1234 = feedback(F123, F4);
z_5 = [0.05 * 180 / pi];
n_5 = [1 0];
F5  = tf(z_5, n_5);
F12345 = F1234 * F5;

% --- P-Regler WOK ---
Fo_P = 1 * F12345;
poles_open = pole(Fo_P);

p_deriv = [1.44e-8, 1.6e-5, 3.6e-4];
s_branch_roots = roots(p_deriv);
s_P_branch = max(s_branch_roots); % -22.975 s^-1
Z_gain = 0.4 * 0.03 * 0.05 * (180/pi);
K_P_opt = - (4.8e-9 * s_P_branch^3 + 8e-6 * s_P_branch^2 + 3.6e-4 * s_P_branch) / Z_gain;

% Sehr feines k-Gitter direkt um den Verzweigungspunkt K_P_opt fuer exakte Symmetrie
dk_fine = logspace(-9, -2, 350);
k_p_vec = unique(sort([ ...
    linspace(0, K_P_opt, 1200), ...
    K_P_opt - dk_fine, K_P_opt, K_P_opt + dk_fine, ...
    linspace(K_P_opt, 5, 1500), linspace(5, 100, 1000)]));
k_p_vec = k_p_vec(k_p_vec >= 0);
[r_P, ~] = rlocus(Fo_P, k_p_vec);

% Plot 1: WOK P-Regler (Gesamt + Zoom)
fig1 = figure('Position', [100, 100, 1150, 440], 'Color', 'w');
tlo1 = tiledlayout(fig1, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

ax1a = nexttile(tlo1, 1);
hold(ax1a, 'on'); grid(ax1a, 'on'); box(ax1a, 'on');
xline(ax1a, 0, '--', 'Color', [0.5 0.5 0.5], 'HandleVisibility', 'off');
yline(ax1a, 0, '--', 'Color', [0.5 0.5 0.5], 'HandleVisibility', 'off');
colors_wok = [0.00 0.38 0.82; 0.85 0.33 0.10; 0.10 0.60 0.25];
for b = 1:size(r_P, 1)
    plot(ax1a, real(r_P(b,:)), imag(r_P(b,:)), 'LineWidth', 2.2, 'Color', colors_wok(b,:));
end
plot(ax1a, real(poles_open), imag(poles_open), 'kx', 'MarkerSize', 10, 'LineWidth', 2);
xlabel(ax1a, 'Realteil \sigma [s^{-1}]', 'FontWeight', 'bold');
ylabel(ax1a, 'Imaginaerteil j\omega [s^{-1}]', 'FontWeight', 'bold');
title(ax1a, 'WOK mit P-Regler (Gesamtansicht)', 'FontWeight', 'bold');
xlim(ax1a, [-2000 200]); ylim(ax1a, [-1200 1200]);

ax1b = nexttile(tlo1, 2);
hold(ax1b, 'on'); grid(ax1b, 'on'); box(ax1b, 'on');
xline(ax1b, 0, '--', 'Color', [0.5 0.5 0.5], 'HandleVisibility', 'off');
yline(ax1b, 0, '--', 'Color', [0.5 0.5 0.5], 'HandleVisibility', 'off');
for b = 1:size(r_P, 1)
    plot(ax1b, real(r_P(b,:)), imag(r_P(b,:)), 'LineWidth', 2.2, 'Color', colors_wok(b,:), 'HandleVisibility', 'off');
end
h_p0 = plot(ax1b, real(poles_open), imag(poles_open), 'kx', 'MarkerSize', 10, 'LineWidth', 2);
h_popt = plot(ax1b, s_P_branch, 0, 'ro', 'MarkerSize', 9, 'MarkerFaceColor', 'r');
text(ax1b, s_P_branch - 1, 13, sprintf('K_{P,opt} = %.4f V/°\n(mit PWM*12: %.4f)\ns_{1,2} = %.1f s^{-1} (D=1)', K_P_opt, K_P_opt/12, s_P_branch), ...
    'FontSize', 9, 'FontWeight', 'bold', 'Color', [0.8 0 0], 'BackgroundColor', 'w', 'EdgeColor', [0.8 0 0]);
xlabel(ax1b, 'Realteil \sigma [s^{-1}]', 'FontWeight', 'bold');
ylabel(ax1b, 'Imaginaerteil j\omega [s^{-1}]', 'FontWeight', 'bold');
title(ax1b, 'WOK mit P-Regler (Dominanter Bereich)', 'FontWeight', 'bold');
xlim(ax1b, [-60 5]); ylim(ax1b, [-50 50]);
lgd = legend(ax1b, [h_p0, h_popt], {'Offene Pole (0; -46,3)', 'Optimum D=1 (K_P = 0,1195)'}, 'Location', 'northwest');
set(lgd, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', [0.3 0.3 0.3]);

exportgraphics(fig1, fullfile(img_dir, 'plot_v3_wok_p_regler.png'), 'Resolution', 300, 'BackgroundColor', 'white');

% --- PIDT1-Regler WOK ---
T   = 0.001;
sN1 = -10;
sN2 = -30;
Q   = 1 / (sN1 * sN2);
TN  = 40/300 - T;             % 0.13233 s
TV  = (1/300 - T*TN) / TN;    % 0.02419 s

z_R = [(T*TN + TN*TV), (T + TN), 1];
n_R = [(T*TN), TN, 0];
F_R_PIDT1 = tf(z_R, n_R);
Fo_PID = F_R_PIDT1 * F12345;

% Adaptives + um K_opt = 0.0695 hochaufgeloestes k-Gitter fuer exakte Symmetrie
[~, k_auto_pid] = rlocus(Fo_PID);
K_pid_opt = 0.069546; % exakter Verzweigungspunkt bei s = -16.4 s^-1
dk_pid = logspace(-9, -2, 400);
k_pid_vec = unique(sort([ ...
    k_auto_pid(:).', ...
    linspace(0, 0.069, 800), ...
    K_pid_opt - dk_pid, K_pid_opt, K_pid_opt + dk_pid, ...
    linspace(0.07, 0.25, 1000), linspace(0.25, 5, 800), linspace(5, 250, 800)]));
k_pid_vec = k_pid_vec(k_pid_vec >= 0 & isfinite(k_pid_vec));
[r_PID, ~] = rlocus(Fo_PID, k_pid_vec);
poles_pid_open = pole(Fo_PID);
zeros_pid_open = zero(Fo_PID);

fig2 = figure('Position', [100, 100, 1150, 440], 'Color', 'w');
tlo2 = tiledlayout(fig2, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

ax2a = nexttile(tlo2, 1);
hold(ax2a, 'on'); grid(ax2a, 'on'); box(ax2a, 'on');
xline(ax2a, 0, '--', 'Color', [0.5 0.5 0.5], 'HandleVisibility', 'off');
yline(ax2a, 0, '--', 'Color', [0.5 0.5 0.5], 'HandleVisibility', 'off');
cols_pid = lines(size(r_PID, 1));
for b = 1:size(r_PID, 1)
    plot(ax2a, real(r_PID(b,:)), imag(r_PID(b,:)), 'LineWidth', 2.0, 'Color', cols_pid(b,:));
end
plot(ax2a, real(poles_pid_open), imag(poles_pid_open), 'kx', 'MarkerSize', 9, 'LineWidth', 1.8);
plot(ax2a, real(zeros_pid_open), imag(zeros_pid_open), 'bo', 'MarkerSize', 8, 'LineWidth', 1.8);
xlabel(ax2a, 'Realteil \sigma [s^{-1}]', 'FontWeight', 'bold');
ylabel(ax2a, 'Imaginaerteil j\omega [s^{-1}]', 'FontWeight', 'bold');
title(ax2a, 'WOK mit PIDT1-Regler (Gesamtansicht)', 'FontWeight', 'bold');
xlim(ax2a, [-3500 500]); ylim(ax2a, [-2500 2500]);

ax2b = nexttile(tlo2, 2);
hold(ax2b, 'on'); grid(ax2b, 'on'); box(ax2b, 'on');
xline(ax2b, 0, '--', 'Color', [0.5 0.5 0.5], 'HandleVisibility', 'off');
yline(ax2b, 0, '--', 'Color', [0.5 0.5 0.5], 'HandleVisibility', 'off');
for b = 1:size(r_PID, 1)
    plot(ax2b, real(r_PID(b,:)), imag(r_PID(b,:)), 'LineWidth', 2.2, 'Color', cols_pid(b,:), 'HandleVisibility', 'off');
end
h_pp = plot(ax2b, real(poles_pid_open), imag(poles_pid_open), 'kx', 'MarkerSize', 10, 'LineWidth', 2);
h_zz = plot(ax2b, real(zeros_pid_open), imag(zeros_pid_open), 'bo', 'MarkerSize', 9, 'LineWidth', 2, 'MarkerFaceColor', 'w');
h_kopt = plot(ax2b, -16.4, 0, 'rs', 'MarkerSize', 9, 'MarkerFaceColor', 'r');
text(ax2b, -26.5, 6.2, sprintf('Gain K = 0,0695 (\\approx 0,07)\nPol: s = -16,4 s^{-1}\nDaempfung D = 1 (0%% Overshoot)'), ...
    'FontSize', 9, 'FontWeight', 'bold', 'Color', [0.8 0 0], 'BackgroundColor', 'w', 'EdgeColor', [0.8 0 0]);
xlabel(ax2b, 'Realteil \sigma [s^{-1}]', 'FontWeight', 'bold');
ylabel(ax2b, 'Imaginaerteil j\omega [s^{-1}]', 'FontWeight', 'bold');
title(ax2b, 'WOK mit PIDT1-Regler (Dominanter Bereich)', 'FontWeight', 'bold');
xlim(ax2b, [-35 2]); ylim(ax2b, [-12 12]);
lgd = legend(ax2b, [h_pp, h_zz, h_kopt], {'Offene Pole (0, 0, -46.3)', 'Reglernullstellen (-10, -30)', 'Auslegungspunkt K = 0,0695'}, 'Location', 'southwest');
set(lgd, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', [0.3 0.3 0.3]);

exportgraphics(fig2, fullfile(img_dir, 'plot_v3_wok_pidt1_regler.png'), 'Resolution', 300, 'BackgroundColor', 'white');


%% ========================================================================
%% 2. SIMULATION P-REGLER (DK_V3_PRegler.slx Struktur: Sprung 10 -> 60 deg)
%% ========================================================================
% Wir nutzen DK_V3_PRegler.slx oder unser Modell fuer die P-Regler-Kurven:
mdl_p = 'DK_V3_PRegler';
if bdIsLoaded(mdl_p), close_system(mdl_p, 0); end
load_system(fullfile(script_dir, 'DK_V3_PRegler.slx'));
set_param([mdl_p '/Pos_mot [rad]'], 'Numerator', '1', 'Denominator', '[1 0]');

% Da TransferFcn Pos_mot [rad] in DK_V3_PRegler.slx bei 0 startet, prüfen wir den Sprung:
% In DK_V3_PRegler.slx vom Prof springt WinkelSprung von 10 auf 60 bei t = 1 s.
% Wir simulieren mit einem sauberen P-Modell (Start bei 10 deg, Sprung bei t = 0 s auf 60 deg):
close_system(mdl_p, 0);

% Baue bzw. aktualisiere DK_V3_PIDT1_Regler.slx exakt nach dem Labor-Modell
% mit:
% - WinkelSprung (10 -> 60 deg)
% - Fuehrungsgroessenfilter: 1 / (0.1*s + 1)
% - Sum (|+-)
% - PID Controller (P, I = P/0.132, D = P*0.024, N = 1000, LimitOutput = on [-1, 1], AntiWindupMode = clamping)
% - +-100% Saturation (UpperLimit = 1, LowerLimit = -1) fuer PWM
% - Batt (Gain = 12) fuer 12V Batteriespannung
mdl_pid = 'DK_V3_PIDT1_Regler';
if bdIsLoaded(mdl_pid), close_system(mdl_pid, 0); end
load_system(fullfile(script_dir, 'DK_V3_PIDT1_Regler.slx'));

% Stelle sicher, dass im PID Controller Block Anti-Windup (clamping) auf [-1, 1] (entspricht +-100% PWM) aktiviert ist
% und Fuehrungsgroessenfilter 1/(0.1s+1), Saturation +-100% [-1, 1] sowie Batt = 12 eingestellt sind:
set_param([mdl_pid '/+-100%'], 'UpperLimit', '1', 'LowerLimit', '-1');
set_param([mdl_pid '/Batt'], 'Gain', '12');
set_param([mdl_pid '/PID Controller'], ...
    'Controller', 'PID', 'Form', 'Parallel', ...
    'P', '0.13', 'I', '0.13/0.132', 'D', '0.13*0.024', 'N', '1000', ...
    'LimitOutput', 'on', 'UpperSaturationLimit', '1', 'LowerSaturationLimit', '-1', ...
    'AntiWindupMode', 'clamping');

% Exportiere Screenshot des Simulink-Modells DK_V3_PIDT1_Regler.slx
print(['-s' mdl_pid], '-dpng', '-r300', fullfile(img_dir, 'plot_v3_simulink_blockschaltbild.png'));
save_system(mdl_pid, fullfile(script_dir, 'DK_V3_PIDT1_Regler.slx'));
Simulink.exportToVersion(mdl_pid, fullfile(script_dir, 'DK_V3_PIDT1_Regler_R2024a.slx'), 'R2024a');

% Fuer die Simulationen fuegen wir temporaer Signal-Logging an den wichtigen Ports hinzu:
ph_wsp  = get_param([mdl_pid '/WinkelSprung'], 'PortHandles');
ph_filt = get_param([mdl_pid '/Fürungsgrößenfilter'], 'PortHandles');
ph_batt = get_param([mdl_pid '/Batt'], 'PortHandles');
ph_imot = get_param([mdl_pid '/I Mot [A]'], 'PortHandles');
ph_w    = get_param([mdl_pid '/w in [rad//s]'], 'PortHandles');
ph_pos  = get_param([mdl_pid '/Pos_thr [°]'], 'PortHandles');

set_param(ph_wsp.Outport(1),  'DataLogging', 'on', 'DataLoggingNameMode', 'Custom', 'DataLoggingName', 'log_cmd');
set_param(ph_filt.Outport(1), 'DataLogging', 'on', 'DataLoggingNameMode', 'Custom', 'DataLoggingName', 'log_filt');
set_param(ph_batt.Outport(1), 'DataLogging', 'on', 'DataLoggingNameMode', 'Custom', 'DataLoggingName', 'log_umot');
set_param(ph_imot.Outport(1), 'DataLogging', 'on', 'DataLoggingNameMode', 'Custom', 'DataLoggingName', 'log_imot');
set_param(ph_w.Outport(1),    'DataLogging', 'on', 'DataLoggingNameMode', 'Custom', 'DataLoggingName', 'log_w');
set_param(ph_pos.Outport(1),  'DataLogging', 'on', 'DataLoggingNameMode', 'Custom', 'DataLoggingName', 'log_pos');

set_param(mdl_pid, 'Solver', 'ode23tb', 'RelTol', '1e-4', 'AbsTol', '1e-6', 'MaxStep', '5e-4');
set_param([mdl_pid '/WinkelSprung'], 'Time', '0.1', 'Before', '10', 'After', '60');

%% 2.1 P-Regler Simulationen (ohne Vorfilter, reiner P-Betrieb, mit und ohne PWM*12)
% Wir deaktivieren für den P-Regler-Test das Vorfilter (1 / (1e-6 s + 1)) und I=0, D=0:
set_param([mdl_pid '/Fürungsgrößenfilter'], 'Denominator', '[1e-6 1]');
set_param([mdl_pid '/PID Controller'], 'LimitOutput', 'off', 'AntiWindupMode', 'none');

% Um genau die P-Verstärkungen bezogen auf U_Mot [V/deg] zu testen (oder via Batt=12):
% Wenn Batt = 12 im Pfad ist, entspricht Regler-P = K_P_V / 12 einer effektiven Verstärkung K_P_V [V/deg].
KP_V_list = [K_P_opt, 0.25, 0.50, 1.00, 2.00];
sim_P_results = cell(length(KP_V_list), 1);

for i = 1:length(KP_V_list)
    kp_v = KP_V_list(i);
    set_param([mdl_pid '/PID Controller'], 'P', num2str(kp_v / 12, '%.8f'), 'I', '0', 'D', '0', 'N', '1000');
    out = sim(mdl_pid, 'StopTime', '1.2');
    logs = out.logsout;
    sim_P_results{i}.t    = logs.get('log_pos').Values.Time;
    sim_P_results{i}.pos  = logs.get('log_pos').Values.Data;
    sim_P_results{i}.cmd  = logs.get('log_cmd').Values.Data;
    sim_P_results{i}.umot = logs.get('log_umot').Values.Data;
    sim_P_results{i}.KP   = kp_v;
    fprintf('P-Regler K_P = %.4f V/deg: Endwert = %.2f deg (e_inf = %.2f deg), Max = %.2f deg\n', ...
        kp_v, sim_P_results{i}.pos(end), 60 - sim_P_results{i}.pos(end), max(sim_P_results{i}.pos));
end

fig3 = figure('Position', [100, 100, 1150, 420], 'Color', 'w');
tlo3 = tiledlayout(fig3, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

ax3a = nexttile(tlo3, 1);
hold(ax3a, 'on'); grid(ax3a, 'on'); box(ax3a, 'on');
plot(ax3a, sim_P_results{1}.t, sim_P_results{1}.cmd, 'k--', 'LineWidth', 1.6, 'DisplayName', 'Sollwert (10° \rightarrow 60°)');
cols_p = [0.85 0.33 0.10; 0.93 0.69 0.13; 0.10 0.60 0.25; 0.00 0.38 0.82; 0.49 0.18 0.56];
for i = 1:length(KP_V_list)
    lbl = sprintf('K_P = %.2f V/° (\\phi_{\\infty} = %.1f°)', KP_V_list(i), sim_P_results{i}.pos(end));
    if i == 1
        lbl = sprintf('K_{P,WOK} = %.4f V/° (\\phi_{\\infty} = %.1f°)', KP_V_list(i), sim_P_results{i}.pos(end));
    end
    plot(ax3a, sim_P_results{i}.t, sim_P_results{i}.pos, 'LineWidth', 2.0, 'Color', cols_p(i,:), 'DisplayName', lbl);
end
xlabel(ax3a, 'Zeit t [s]', 'FontWeight', 'bold');
ylabel(ax3a, 'Klappenwinkel \phi_{DK} [°]', 'FontWeight', 'bold');
title(ax3a, 'Sprungantwort 10° \rightarrow 60° mit P-Regler (Klappenposition)', 'FontWeight', 'bold');
xlim(ax3a, [0 1.2]); ylim(ax3a, [0 70]);
lgd = legend(ax3a, 'Location', 'southeast', 'FontSize', 8.2);
set(lgd, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', [0.3 0.3 0.3]);

ax3b = nexttile(tlo3, 2);
hold(ax3b, 'on'); grid(ax3b, 'on'); box(ax3b, 'on');
for i = 1:length(KP_V_list)
    plot(ax3b, sim_P_results{i}.t, sim_P_results{i}.umot, 'LineWidth', 1.8, 'Color', cols_p(i,:), ...
        'DisplayName', sprintf('K_P = %.4g V/°', KP_V_list(i)));
end
yline(ax3b, 2.30, 'r:', 'LineWidth', 1.4, 'DisplayName', 'Min. Haltespannung Feder (\approx 2,3 V)');
xlabel(ax3b, 'Zeit t [s]', 'FontWeight', 'bold');
ylabel(ax3b, 'Motorspannung U_{Mot} [V]', 'FontWeight', 'bold');
title(ax3b, 'Motorspannung U_{Mot} (nach \pm 100% PWM \cdot 12 V)', 'FontWeight', 'bold');
xlim(ax3b, [0 1.2]); ylim(ax3b, [-4 13]);
lgd = legend(ax3b, 'Location', 'northeast', 'FontSize', 8.2);
set(lgd, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', [0.3 0.3 0.3]);

exportgraphics(fig3, fullfile(img_dir, 'plot_v3_sim_p_regler.png'), 'Resolution', 300, 'BackgroundColor', 'white');


%% ========================================================================
%% 3. SIMULATION PIDT1-REGLER EXAKT NACH MITSCHRIFTEN.DOCX & DK_V3_PIDT1_Regler.slx
%% ========================================================================
% In Mitschriften.docx wurden exakt untersucht:
% 1) K = 0.07 OHNE PT1-Führungsgrößenfilter -> deutliches Überschwingen (wegen Nullstelle bei -10) + Oszillation
% 2) K = 0.07 MIT PT1-Führungsgrößenfilter 1/(0.1s+1) & Anti-Windup -> kaum Überschwingen (~0.4°), sanfter Stromverlauf
% 3) K = 0.13 MIT PT1-Führungsgrößenfilter 1/(0.1s+1) & Anti-Windup -> noch besser (~0.2° Überschwingen), sehr guter Stromverlauf
% 4) K = 1.00 MIT PT1-Führungsgrößenfilter 1/(0.1s+1) & Anti-Windup -> Fehler < 0.01°, ABER kritischer Stromverlauf
%    (viele Flankenwechsel, negativer Strom zum Bremsen, hohe Getriebebelastung & Wärmeverluste!)

cases = {
    struct('K', 0.07, 'filt', '[1e-6 1]', 'aw', 'none',     'lim', 'off', 'label', 'K = 0,07 ohne Vorfilter (Überschwingen durch s_{N1}=-10)'), ...
    struct('K', 0.07, 'filt', '[0.1 1]',  'aw', 'clamping', 'lim', 'on',  'label', 'K = 0,07 mit PT_1-Filter + AW (\Delta\phi \approx 0,4°, sanfter Strom)'), ...
    struct('K', 0.13, 'filt', '[0.1 1]',  'aw', 'clamping', 'lim', 'on',  'label', 'K = 0,13 mit PT_1-Filter + AW (\Delta\phi \approx 0,2°, Optimum)'), ...
    struct('K', 1.00, 'filt', '[0.1 1]',  'aw', 'clamping', 'lim', 'on',  'label', 'K = 1,00 mit PT_1-Filter + AW (<0,01°, kritischer Bremsstrom!)')
};

res_pid = cell(length(cases), 1);
for idx = 1:length(cases)
    c = cases{idx};
    set_param([mdl_pid '/Fürungsgrößenfilter'], 'Denominator', c.filt);
    set_param([mdl_pid '/PID Controller'], ...
        'P', num2str(c.K, '%.6f'), ...
        'I', num2str(c.K / 0.132, '%.6f'), ...
        'D', num2str(c.K * 0.024, '%.6f'), ...
        'N', '1000', ...
        'LimitOutput', c.lim, 'UpperSaturationLimit', '1', 'LowerSaturationLimit', '-1', ...
        'AntiWindupMode', c.aw);
    out = sim(mdl_pid, 'StopTime', '1.0');
    logs = out.logsout;
    res_pid{idx}.t    = logs.get('log_pos').Values.Time;
    res_pid{idx}.pos  = logs.get('log_pos').Values.Data;
    res_pid{idx}.cmd  = logs.get('log_cmd').Values.Data;
    res_pid{idx}.filt = logs.get('log_filt').Values.Data;
    res_pid{idx}.imot = logs.get('log_imot').Values.Data;
    res_pid{idx}.umot = logs.get('log_umot').Values.Data;
    res_pid{idx}.w    = logs.get('log_w').Values.Data;
    res_pid{idx}.c    = c;
    
    % Werte nach Einschwingen (t > 0.1 s):
    mask_step = res_pid{idx}.t >= 0.1;
    max_pos = max(res_pid{idx}.pos(mask_step));
    end_pos = res_pid{idx}.pos(end);
    min_i   = min(res_pid{idx}.imot(mask_step));
    max_i   = max(res_pid{idx}.imot(mask_step));
    fprintf('Case %d (%s):\n   Max = %.2f deg (Overshoot = %.2f deg), End = %.3f deg, I_Mot = [%.2f A .. %.2f A]\n', ...
        idx, c.label, max_pos, max_pos - 60, end_pos, min_i, max_i);
end

fig4 = figure('Position', [80, 80, 1180, 560], 'Color', 'w');
tlo4 = tiledlayout(fig4, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

cols_c = [0.85 0.33 0.10;  % Orange: K=0.07 ohne Filter
          0.93 0.69 0.13;  % Gelb/Gold: K=0.07 mit Filter
          0.10 0.60 0.25;  % Grün: K=0.13 mit Filter (Optimum)
          0.00 0.38 0.82]; % Blau: K=1.00 mit Filter (Kritischer Strom)

% Subplot 1: Klappenwinkel phi_DK (Gesamtverlauf 10° -> 60°)
ax4_1 = nexttile(tlo4, 1);
hold(ax4_1, 'on'); grid(ax4_1, 'on'); box(ax4_1, 'on');
plot(ax4_1, res_pid{2}.t, res_pid{2}.cmd, 'k--', 'LineWidth', 1.3, 'DisplayName', 'Sollwert (10° \rightarrow 60°)');
plot(ax4_1, res_pid{2}.t, res_pid{2}.filt, ':', 'Color', [0.45 0.45 0.45], 'LineWidth', 1.5, 'DisplayName', 'PT_1-Vorfilter 1/(0,1s+1)');
for idx = 1:length(cases)
    plot(ax4_1, res_pid{idx}.t, res_pid{idx}.pos, 'LineWidth', 1.9, 'Color', cols_c(idx,:), 'DisplayName', cases{idx}.label);
end
xlabel(ax4_1, 'Zeit t [s]', 'FontWeight', 'bold');
ylabel(ax4_1, 'Klappenwinkel \phi_{DK} [°]', 'FontWeight', 'bold');
title(ax4_1, '1) Klappenwinkel \phi_{DK} (Sprung 10° \rightarrow 60° bei t = 0,1 s)', 'FontWeight', 'bold');
xlim(ax4_1, [0.05 1.0]); ylim(ax4_1, [5 70]);
lgd = legend(ax4_1, 'Location', 'southeast', 'FontSize', 7.3);
set(lgd, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', [0.3 0.3 0.3]);

% Subplot 2: Zoom auf das Einschwingen am Sollwert 60° (58° .. 67°)
ax4_2 = nexttile(tlo4, 2);
hold(ax4_2, 'on'); grid(ax4_2, 'on'); box(ax4_2, 'on');
yline(ax4_2, 60.0, 'k--', 'LineWidth', 1.3, 'DisplayName', 'Sollwert 60,0°');
yline(ax4_2, 60.5, 'r:', 'LineWidth', 1.1, 'DisplayName', 'Max. Überschwingen (+0,5°)');
yline(ax4_2, 59.75, 'b:', 'LineWidth', 1.1, 'DisplayName', 'Genauigkeitstoleranz (\pm0,25°)');
yline(ax4_2, 60.25, 'b:', 'LineWidth', 1.1, 'HandleVisibility', 'off');
for idx = 1:length(cases)
    mask_s = res_pid{idx}.t >= 0.1;
    ov = max(res_pid{idx}.pos(mask_s)) - 60;
    plot(ax4_2, res_pid{idx}.t, res_pid{idx}.pos, 'LineWidth', 2.0, 'Color', cols_c(idx,:), ...
        'DisplayName', sprintf('K = %.2f (%s): \\Delta\\phi_{ü} = +%.2f°', cases{idx}.K, ...
        ternary(idx==1, 'ohne Filter', 'mit PT_1+AW'), ov));
end
xlabel(ax4_2, 'Zeit t [s]', 'FontWeight', 'bold');
ylabel(ax4_2, 'Klappenwinkel \phi_{DK} [°]', 'FontWeight', 'bold');
title(ax4_2, '2) Detailansicht Zielbereich (60°): Überschwingen & Genauigkeit', 'FontWeight', 'bold');
xlim(ax4_2, [0.15 1.0]); ylim(ax4_2, [58.5 67.5]);
lgd = legend(ax4_2, 'Location', 'northeast', 'FontSize', 7.5);
set(lgd, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', [0.3 0.3 0.3]);

% Subplot 3: Motorstrom I_Mot [A] (Vergleich sanfter Verlauf K=0.07/0.13 vs. Flankenwechsel/Bremsstrom bei K=1.0)
ax4_3 = nexttile(tlo4, 3);
hold(ax4_3, 'on'); grid(ax4_3, 'on'); box(ax4_3, 'on');
for idx = [4, 1, 2, 3] % Plot K=1 zuerst im Hintergrund, damit man K=0.07 und 0.13 davor klar sieht
    lw = 1.9;
    if idx == 4, lw = 1.4; end
    mask_s = res_pid{idx}.t >= 0.1;
    plot(ax4_3, res_pid{idx}.t, res_pid{idx}.imot, 'LineWidth', lw, 'Color', cols_c(idx,:), ...
        'DisplayName', sprintf('K = %.2f (%s): I \\in [%.1f A, +%.1f A]', cases{idx}.K, ...
        ternary(idx==1, 'ohne Filter', 'mit PT_1+AW'), min(res_pid{idx}.imot(mask_s)), max(res_pid{idx}.imot(mask_s))));
end
yline(ax4_3, 0, 'k-', 'LineWidth', 0.8, 'HandleVisibility', 'off');
xlabel(ax4_3, 'Zeit t [s]', 'FontWeight', 'bold');
ylabel(ax4_3, 'Motorstrom I_{Mot} [A]', 'FontWeight', 'bold');
title(ax4_3, '3) Motorstrom I_{Mot} (Negativer Bremsstrom & Flankenwechsel bei K = 1!)', 'FontWeight', 'bold');
xlim(ax4_3, [0.08 0.40]); ylim(ax4_3, [-4.8 5.2]);
lgd = legend(ax4_3, 'Location', 'northeast', 'FontSize', 7.5);
set(lgd, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', [0.3 0.3 0.3]);

% Subplot 4: Motorspannung U_Mot [V] nach +-100% PWM und * 12 V Batt
ax4_4 = nexttile(tlo4, 4);
hold(ax4_4, 'on'); grid(ax4_4, 'on'); box(ax4_4, 'on');
for idx = [4, 1, 2, 3]
    lw = 1.8;
    if idx == 4, lw = 1.3; end
    plot(ax4_4, res_pid{idx}.t, res_pid{idx}.umot, 'LineWidth', lw, 'Color', cols_c(idx,:), ...
        'DisplayName', sprintf('K = %.2f (%s)', cases{idx}.K, ternary(idx==1, 'ohne Filter', 'mit PT_1+AW')));
end
yline(ax4_4, 2.30, 'r:', 'LineWidth', 1.2, 'DisplayName', 'Stat. Haltespannung Feder (\approx 2,3 V)');
xlabel(ax4_4, 'Zeit t [s]', 'FontWeight', 'bold');
ylabel(ax4_4, 'Motorspannung U_{Mot} [V]', 'FontWeight', 'bold');
title(ax4_4, '4) Stellgröße U_{Mot} (nach \pm100% PWM-Saturation \cdot 12 V)', 'FontWeight', 'bold');
xlim(ax4_4, [0.08 0.40]); ylim(ax4_4, [-13 13]);
lgd = legend(ax4_4, 'Location', 'northeast', 'FontSize', 7.5);
set(lgd, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', [0.3 0.3 0.3]);

exportgraphics(fig4, fullfile(img_dir, 'plot_v3_sim_pidt1_regler.png'), 'Resolution', 300, 'BackgroundColor', 'white');

% Setze DK_V3_PIDT1_Regler.slx wieder sauber auf die optimale Einstellung (K = 0.13, PT1-Filter [0.1 1], Anti-Windup clamping, ohne Logging-Flags)
set_param(ph_wsp.Outport(1),  'DataLogging', 'off');
set_param(ph_filt.Outport(1), 'DataLogging', 'off');
set_param(ph_batt.Outport(1), 'DataLogging', 'off');
set_param(ph_imot.Outport(1), 'DataLogging', 'off');
set_param(ph_w.Outport(1),    'DataLogging', 'off');
set_param(ph_pos.Outport(1),  'DataLogging', 'off');

set_param([mdl_pid '/WinkelSprung'], 'Time', '1', 'Before', '10', 'After', '60');
set_param([mdl_pid '/Fürungsgrößenfilter'], 'Denominator', '[0.1 1]');
set_param([mdl_pid '/+-100%'], 'UpperLimit', '1', 'LowerLimit', '-1');
set_param([mdl_pid '/Batt'], 'Gain', '12');
set_param([mdl_pid '/PID Controller'], ...
    'P', '0.13', 'I', '0.13/0.132', 'D', '0.13*0.024', 'N', '1000', ...
    'LimitOutput', 'on', 'UpperSaturationLimit', '1', 'LowerSaturationLimit', '-1', ...
    'AntiWindupMode', 'clamping');

save_system(mdl_pid, fullfile(script_dir, 'DK_V3_PIDT1_Regler.slx'));
Simulink.exportToVersion(mdl_pid, fullfile(script_dir, 'DK_V3_PIDT1_Regler_R2024a.slx'), 'R2024a');
close_system(mdl_pid, 0);


%% ========================================================================
%% 4. TESTFRAGEN-PLOTS (KAPITEL 4) -> IM UNTERORDNER images/
%% ========================================================================
s = tf('s');
Fo_test = (s + 1) / (s^2 * (s + 3));

fig5 = figure('Position', [100, 100, 620, 460], 'Color', 'w');
ax5 = axes(fig5);
hold(ax5, 'on'); grid(ax5, 'on'); box(ax5, 'on');
xline(ax5, 0, '--', 'Color', [0.5 0.5 0.5], 'HandleVisibility', 'off');
yline(ax5, 0, '--', 'Color', [0.5 0.5 0.5], 'HandleVisibility', 'off');

k_test = [linspace(0, 1, 1000), linspace(1, 20, 2000), linspace(20, 100, 1000)];
r_test = rlocus(Fo_test, k_test);
cols_t = [0.00 0.38 0.82; 0.85 0.33 0.10; 0.10 0.60 0.25];
for b = 1:size(r_test, 1)
    plot(ax5, real(r_test(b,:)), imag(r_test(b,:)), 'LineWidth', 2.4, 'Color', cols_t(b,:));
end
xline(ax5, -1, ':', 'Color', [0.4 0.4 0.4], 'LineWidth', 1.5);
h_tp = plot(ax5, [0, 0, -3], [0, 0, 0], 'kx', 'MarkerSize', 11, 'LineWidth', 2.2);
h_tz = plot(ax5, -1, 0, 'bo', 'MarkerSize', 10, 'LineWidth', 2.2, 'MarkerFaceColor', 'w');
text(ax5, 0.1, 0.35, 's_{P1,2} = 0 (Doppelpol)', 'FontWeight', 'bold', 'FontSize', 9.5);
text(ax5, -3.4, 0.35, 's_{P3} = -3', 'FontWeight', 'bold', 'FontSize', 9.5);
text(ax5, -0.9, -0.35, 's_{N1} = -1 (s_W = -1)', 'FontWeight', 'bold', 'FontSize', 9.5, 'Color', [0 0.38 0.82]);
xlabel(ax5, 'Realteil \sigma [s^{-1}]', 'FontWeight', 'bold');
ylabel(ax5, 'Imaginaerteil j\omega [s^{-1}]', 'FontWeight', 'bold');
title(ax5, 'Testfrage: WOK fuer s_{P1,2} = 0, s_{P3} = -3, s_{N1} = -1', 'FontWeight', 'bold');
xlim(ax5, [-4 1]); ylim(ax5, [-3.5 3.5]);
lgd = legend(ax5, [h_tp, h_tz], {'Pole (0, 0, -3)', 'Nullstelle (-1)'}, 'Location', 'northwest');
set(lgd, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', [0.3 0.3 0.3]);

exportgraphics(fig5, fullfile(img_dir, 'plot_v3_testfrage_wok.png'), 'Resolution', 300, 'BackgroundColor', 'white');

% 4.2 Testfrage 6: PT1, PD, PDT1
fig6 = figure('Position', [100, 100, 1180, 560], 'Color', 'w');
tlo6 = tiledlayout(fig6, 2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');

ax6_1 = nexttile(tlo6, 1);
hold(ax6_1, 'on'); grid(ax6_1, 'on'); box(ax6_1, 'on');
xline(ax6_1, 0, 'k-'); yline(ax6_1, 0, 'k-');
plot(ax6_1, -2, 0, 'rx', 'MarkerSize', 12, 'LineWidth', 2.5);
text(ax6_1, -2.3, 0.25, 's_P = -1/T_1', 'FontWeight', 'bold', 'Color', 'r');
title(ax6_1, 'PT_1-Glied: Pol-/Nullstellenplan', 'FontWeight', 'bold');
xlabel(ax6_1, 'Realteil \sigma'); ylabel(ax6_1, 'Imaginaerteil j\omega');
xlim(ax6_1, [-4 1]); ylim(ax6_1, [-1 1]);

ax6_2 = nexttile(tlo6, 2);
hold(ax6_2, 'on'); grid(ax6_2, 'on'); box(ax6_2, 'on');
xline(ax6_2, 0, 'k-'); yline(ax6_2, 0, 'k-');
plot(ax6_2, -1, 0, 'bo', 'MarkerSize', 11, 'LineWidth', 2.5, 'MarkerFaceColor', 'w');
text(ax6_2, -1.4, 0.25, 's_N = -1/T_V', 'FontWeight', 'bold', 'Color', 'b');
title(ax6_2, 'Ideales PD-Glied: Pol-/Nullstellenplan', 'FontWeight', 'bold');
xlabel(ax6_2, 'Realteil \sigma'); ylabel(ax6_2, 'Imaginaerteil j\omega');
xlim(ax6_2, [-4 1]); ylim(ax6_2, [-1 1]);

ax6_3 = nexttile(tlo6, 3);
hold(ax6_3, 'on'); grid(ax6_3, 'on'); box(ax6_3, 'on');
xline(ax6_3, 0, 'k-'); yline(ax6_3, 0, 'k-');
plot(ax6_3, -1, 0, 'bo', 'MarkerSize', 11, 'LineWidth', 2.5, 'MarkerFaceColor', 'w');
plot(ax6_3, -5, 0, 'rx', 'MarkerSize', 12, 'LineWidth', 2.5);
text(ax6_3, -1.5, 0.25, 's_N = -1/T_V', 'FontWeight', 'bold', 'Color', 'b');
text(ax6_3, -5.6, 0.25, 's_P = -1/T_1', 'FontWeight', 'bold', 'Color', 'r');
title(ax6_3, 'Reales PDT_1-Glied (T_V > T_1): P/N-Plan', 'FontWeight', 'bold');
xlabel(ax6_3, 'Realteil \sigma'); ylabel(ax6_3, 'Imaginaerteil j\omega');
xlim(ax6_3, [-6.5 1]); ylim(ax6_3, [-1 1]);

t_vec = linspace(0, 2.5, 500);
ax6_4 = nexttile(tlo6, 4);
hold(ax6_4, 'on'); grid(ax6_4, 'on'); box(ax6_4, 'on');
h_pt1 = 1 * (1 - exp(-t_vec / 0.5));
plot(ax6_4, [-0.3 0 t_vec], [0 0 h_pt1], 'LineWidth', 2.2, 'Color', [0.00 0.38 0.82]);
plot(ax6_4, [0 0.5], [0 1], 'r--', 'LineWidth', 1.2);
yline(ax6_4, 1, 'k:', 'K'); xline(ax6_4, 0.5, 'k:', 'T_1');
title(ax6_4, 'PT_1-Glied: Sprungantwort h(t)', 'FontWeight', 'bold');
xlabel(ax6_4, 'Zeit t [s]'); ylabel(ax6_4, 'h(t)');
xlim(ax6_4, [-0.3 2.5]); ylim(ax6_4, [-0.1 1.3]);

ax6_5 = nexttile(tlo6, 5);
hold(ax6_5, 'on'); grid(ax6_5, 'on'); box(ax6_5, 'on');
plot(ax6_5, [-0.3 0 0 2.5], [0 0 1 1], 'LineWidth', 2.2, 'Color', [0.00 0.38 0.82]);
quiver(ax6_5, 0, 0, 0, 2.8, 0, 'r', 'LineWidth', 2.5, 'MaxHeadSize', 0.4);
text(ax6_5, 0.12, 2.3, 'Dirac-Impuls K\cdot T_V\cdot \delta(t) \rightarrow \infty', 'Color', 'r', 'FontWeight', 'bold', 'FontSize', 9);
yline(ax6_5, 1, 'k:', 'K');
title(ax6_5, 'Ideales PD-Glied: Sprungantwort h(t)', 'FontWeight', 'bold');
xlabel(ax6_5, 'Zeit t [s]'); ylabel(ax6_5, 'h(t)');
xlim(ax6_5, [-0.3 2.5]); ylim(ax6_5, [-0.2 3.2]);

ax6_6 = nexttile(tlo6, 6);
hold(ax6_6, 'on'); grid(ax6_6, 'on'); box(ax6_6, 'on');
h_pdt1 = 1 * (1 + (1.0/0.25 - 1) * exp(-t_vec / 0.25));
plot(ax6_6, [-0.3 0 0 t_vec], [0 0 h_pdt1(1) h_pdt1], 'LineWidth', 2.2, 'Color', [0.00 0.38 0.82]);
yline(ax6_6, 1, 'k:', 'K = 1'); yline(ax6_6, 4, 'r:', 'K \cdot T_V / T_1'); xline(ax6_6, 0.25, 'k:', 'T_1');
title(ax6_6, 'Reales PDT_1-Glied: Sprungantwort h(t)', 'FontWeight', 'bold');
xlabel(ax6_6, 'Zeit t [s]'); ylabel(ax6_6, 'h(t)');
xlim(ax6_6, [-0.3 2.5]); ylim(ax6_6, [-0.2 4.5]);

exportgraphics(fig6, fullfile(img_dir, 'plot_v3_testfrage_glieder.png'), 'Resolution', 300, 'BackgroundColor', 'white');

fprintf('=== ALLE PLOTS IM ORDNER images/ UND MODELLE ERFOLGREICH GENERIERT! ===\n');

function out = ternary(cond, a, b)
    if cond, out = a; else, out = b; end
end

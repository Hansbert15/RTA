% VDO-Throttle Typ DKR-01
% PID controller for throttle module

z_1 = [0.4]                  % Übertragungsfunktion (TF) Anker (R, L) Spannung -> Strom
n_1 = [0.0006 1]
F1  = tf(z_1, n_1)

F2  = 0.03                   % TF (= Verstaerkung) Strom -> Moment

z_3 = [1]                    % TF Moment -> Beschleunigung -> Winkelgeschwindigkeit
n_3 = [8e-6 0]
F3  = tf(z_3, n_3)

F123 = F1*F2*F3              % Reihenschaltung der der TF

F4  = 0.03                   % TF (= Verstaerkung) EMK

F1234 = feedback(F123, F4)   % Kreisstruktur (EMK im Rueckfuehrzweig)

z_5 = [0.05 * 180/pi * 12]   % Winkelgeschwindigkeit -> Motorpositnon -> Klappenposition  (Faktor 12 wegen PWM -> Spannung)
n_5 = [1 0]
F5  = tf(z_5, n_5)

F12345 = F1234*F5            % Strecke, ohne Regler

z_r = [1]                    % P-Regler (Reglerverstaerkung = 1)
n_r = [1]

% tn  = 0.132                % PI(DT1)-Regler (K = 1); tn = 0.132; tv = 0.024, t = 0.001 => Nullstellen bei -10 und -30
% tv  = 0.024 
% t   = 0.001
% z_r = [t*tn+tn*tv t+tn 1] 
% n_r = [t*tn tn 0]
               
Fr  = tf(z_r, n_r)           % Regleruebertragungsfunktion

Fo  = F12345 * Fr            % offner Regelkreis

rlocus(Fo)                   % WOK

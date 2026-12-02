function verificar_zarate()
%VERIFICAR_ZARATE Verificaciones de E5.4 y E5.5 para la defensa (Zárate Manchay, Rosa Illari).
%   Escrito con asistencia de IA (23/11/2026, ver anexo de IA). No forma parte de run_all
%   y no cambia results.json. Correr desde 02_Proyecto:
%       addpath('defensa'); verificar_zarate
%   1) Costo de exploración: fórmula  dJ = N sig^2 (Bd' P_K0 Bd + Rd)  frente a results.json.
%   2) Predice y corre: exploración con sig = 1 V en 5 semillas (debe dar ~1/4 de 2 V).
%   3) Reproduce un lote de E5.4 (sig = 2 V, semilla 1, N = 2499) con Q-LS, Q-IV e ID
%      y lo compara con la caché cache/e5_4_lotes.mat. En la PC donde se generó la caché
%      (MATLAB R2021a, laptop de Taipe) la diferencia es ~0. En otra PC difiere: con encoders
%      cuantizados, un redondeo de 1e-16 cambia algún nivel del encoder y la trayectoria se
%      separa (corrida de Zárate, 23/11: ID 0.6 %, Q-LS 10 %, Q-IV 140 %, mal condicionado).
%      Lo que debe repetirse es lo cualitativo: Q-LS falla, Q-IV sesgado, ID el más cercano.
raiz = config_rutas();
p = parametros_qube(); d = diseno_base_qube();
[A, B] = lineal_qube(p);
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, d.Q0, d.R0, p.Ts);
W = [Qd, Nd; Nd', Rd];
[~, Ka] = dare_sda(Ad, Bd, Qd, Rd, Nd);
K0 = d.K0;
Wk = @(K) Qd - Nd*K - K'*Nd' + K'*Rd*K;
R = jsondecode(fileread(fullfile(raiz, 'results.json')));
T = 5; N = round(T/p.Ts) - 1;                          % 2499 muestras, como en e5_5_seguridad.m

% ---------- 1) fórmula del costo de exploración ----------
fprintf('\n=== 1) Costo de exploracion: formula frente a results.json ===\n');
PK0 = dlyap_propio(Ad - Bd*K0, Wk(K0));               % P de la politica fija K0 (Lyapunov discreta)
g = Bd'*PK0*Bd + Rd;                                  % costo extra por V^2 de exploracion y muestra
fprintf('Bd''*P_K0*Bd + Rd = %.4e   (N = %d muestras en %g s)\n', g, N, T);
for sig = [0.5, 1, 2, 4]
    fprintf('  sigma = %.1f V  ->  dJ teorico = %.4f\n', sig, N*sig^2*g);
end
fprintf('results.json: costo_exploracion (2 V, simulado, 20 semillas) = %.4f\n', R.costo_exploracion);

% ---------- 2) predice y corre ----------
fprintf('\n=== 2) Predice y corre: sigma = 1 V en 5 semillas ===\n');
fprintf('Prediccion (escala con sigma^2): %.4f\n', N*1^2*g);
dJ = zeros(1, 5);
for s = 1:5
    D1 = experimento_exploracion(K0, 1, s, T); Z1 = [D1.X, D1.U];
    D0 = experimento_exploracion(K0, 0, s, T); Z0 = [D0.X, D0.U];   % mismo ruido de par, sin exploracion
    dJ(s) = sum(sum((Z1*W).*Z1, 2)) - sum(sum((Z0*W).*Z0, 2));
end
fprintf('Simulado: dJ = %s  ->  media %.4f (desv. %.4f)\n', mat2str(dJ, 3), mean(dJ), std(dJ));

% ---------- 3) un lote de E5.4 ----------
fprintf('\n=== 3) Lote de E5.4: sigma = 2 V, semilla 1, N = 2499 (datos x_hat) ===\n');
load(fullfile(raiz, 'cache', 'e5_4_lotes.mat'), 'C');
D = experimento_exploracion(K0, 2, 1, T); i = 1:2499;
K = [ql_lote(D.Xh(i, :), D.U(i), D.Xhn(i, :), W, K0, 8, 'ls', false);     % Q-LS
     ql_lote(D.Xh(i, :), D.U(i), D.Xhn(i, :), W, K0, 8, 'iv', true);      % Q-IV
     ident_dare(D.Xh(i, :), D.U(i), D.Xhn(i, :), Qd, Rd, Nd)];            % ID
Kc = reshape(C.K(C.sigs == 2, 1, 3, [1, 2, 4], :), 3, 4);
nombres = {'Q-LS', 'Q-IV', 'ID'};
fprintf('K_DARE = [%s]\n', sprintf(' %8.2f', Ka));
for m = 1:3
    fprintf('%-5s K = [%s]  error vs K_DARE = %6.1f %%  | dif. con la cache = %.1e\n', nombres{m}, ...
        sprintf(' %8.2f', K(m, :)), 100*norm(K(m, :) - Ka)/norm(Ka), norm(K(m, :) - Kc(m, :))/norm(Kc(m, :)));
end
fprintf('Esperado: Q-LS falla (error ~100 %% o mas), Q-IV queda sesgado, ID es el mas cercano.\n');
fprintf('La diferencia con la cache es ~0 solo en la PC donde se genero (ver la ayuda: help verificar_zarate).\n');
end

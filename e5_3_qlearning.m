function R = e5_3_qlearning()
%E5_3_QLEARNING Inciso E5.3: iteración de política basada en modelo (Hewer) y Q-learning
%   cuadrático (Bradtke, Ydstie y Barto, 1994) con evaluación por mínimos cuadrados.
%   Ts = 2 ms, costo exacto de Van Loan (Qd, Nd, Rd), ganancia inicial segura: K0 continua
%   emulada (rho < 1 a 2 ms). Referencia: Ka de la DARE (dare_sda).
%   1) Hewer: convergencia cuadrática.
%   2) Q-learning sobre el modelo lineal discreto sin ruido (generador de datos): error frente
%      al número de muestras, para N muestras por iteración; excitación persistente (p = 15).
%   3) Sin exploración: rango de los regresores (falla de excitación persistente).
%   4) Con una muestra de retardo: p = 21, referencia Kz de la DARE aumentada.
%   5) Q-learning en el simulador no lineal del kit (estado real, sin ruido ni cuantización).
config_rutas();
p = parametros_qube(); d = diseno_base_qube();
[A, B] = lineal_qube(p);
Ts = p.Ts;
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, d.Q0, d.R0, Ts);
W = [Qd, Nd; Nd', Rd];
[Pa, Ka] = dare_sda(Ad, Bd, Qd, Rd, Nd);
K0 = d.K0;
R.Ka = Ka; R.K0 = K0; R.rho_K0 = max(abs(eig(Ad - Bd*K0)));
x0 = [0; 0.05; 0; 0];
% 1) Hewer
[~, Kh, hh] = dare_hewer(Ad, Bd, Qd, Rd, Nd, K0, 1e-12, 30);
R.hewer.err = arrayfun(@(j) norm(hh.K(j, :) - Ka)/norm(Ka), 1:size(hh.K, 1));
R.hewer.iter = hh.iter; R.hewer.K = Kh;
% 2) Q-learning, modelo lineal sin ruido
Ns = [10, 14, 15, 16, 20, 30, 60, 120];
nit = 12; sig = 0.5; sem = 21;
R.ql_lineal = struct('N', {}, 'muestras', {}, 'err', {}, 'rango', {}, 'muestras_tol', {});
for i = 1:numel(Ns)
    Q = ql_lineal(Ad, Bd, W, K0, Ns(i), nit, sig, x0, sem, 'ls', Ka);
    k = find(Q.err < 1e-6, 1);
    if isempty(k), mt = NaN; else, mt = Q.muestras(k); end
    R.ql_lineal(i) = struct('N', Ns(i), 'muestras', Q.muestras, 'err', Q.err, 'rango', Q.rango, 'muestras_tol', mt);
end
mts = [R.ql_lineal.muestras_tol];
[R.muestras_convergencia, im] = min(mts);
R.N_optimo = Ns(im);
% repetición con 20 semillas para N = 15 y N = 30 (robustez del conteo)
for N = [15, 30]
    v = nan(1, 20);
    for s = 1:20
        Q = ql_lineal(Ad, Bd, W, K0, N, nit, sig, x0, 100 + s, 'ls', Ka);
        k = find(Q.err < 1e-6, 1); if ~isempty(k), v(s) = Q.muestras(k); end
    end
    R.(sprintf('rep_N%d', N)) = v;
end
% 3) sin exploración
Q = ql_lineal(Ad, Bd, W, K0, 60, 1, 0, x0, sem, 'ls', Ka);
R.sin_exploracion.rango = Q.rango(1); R.sin_exploracion.p = 15;
% 4) con retardo: s = [x; v], p = 21
[Az, Bz, Qz, Nz, Rz, Wd] = aumentar_retardo(Ad, Bd, Qd, Nd, Rd);
[~, Kz] = dare_sda(Az, Bz, Qz, Rz, Nz);
Kz0 = [Ka, 0];
R.rho_Kz0 = max(abs(eig(Az - Bz*Kz0)));
Wz = [Qz, Nz; Nz', Rz];
R.ql_retardo = struct('N', {}, 'muestras', {}, 'err', {}, 'rango', {}, 'muestras_tol', {});
for N = [20, 21, 25, 42, 84]
    Q = ql_lineal(Az, Bz, Wz, Kz0, N, nit, sig, [x0; 0], sem, 'ls', Kz);
    k = find(Q.err < 1e-6, 1); if isempty(k), mt = NaN; else, mt = Q.muestras(k); end
    R.ql_retardo(end+1) = struct('N', N, 'muestras', Q.muestras, 'err', Q.err, 'rango', Q.rango, 'muestras_tol', mt);
end
R.Kz = Kz;
% 5) simulador no lineal del kit, estado real, sin ruido
sigs = [0.1, 0.5, 2.0];
R.kit = struct('sig', {}, 'K', {}, 'err', {}, 'muestras', {}, 'rango', {});
for i = 1:numel(sigs)
    c = ctrl_qlearning(K0, W, struct('N', 60, 'nit', 10, 'sig', sigs(i), 'semilla', 31, 'Ts', Ts));
    esc = escenario_qube('C1'); esc.T = 2.0;
    L = simular_qube(c, [], esc, struct('ideal', true));
    H = ql_registro(c, L, true);
    R.kit(end+1) = struct('sig', sigs(i), 'K', H.K(end, :), 'err', norm(H.K(end, :) - Ka)/norm(Ka), ...
        'muestras', 60*10, 'rango', min(H.rango));
    R.kit_err_hist{i} = arrayfun(@(j) norm(H.K(j, :) - Ka)/norm(Ka), 1:size(H.K, 1));
end
R.K_qlearning = R.kit(2).K;                        % configuración de referencia: sig = 0.5 V
R.err_K_qlearning = R.kit(2).err;
% con retardo en el simulador del kit (retardo = 1), p = 21
c = ctrl_qlearning(Kz0, Wd, struct('N', 80, 'nit', 10, 'sig', 0.5, 'semilla', 33, 'Ts', Ts, 'retardo', true));
esc = escenario_qube('C1'); esc.T = 2.0;
L = simular_qube(c, [], esc, struct('ideal', true, 'retardo', 1));
H = ql_registro(c, L, true);
R.kit_retardo.K = H.K(end, :); R.kit_retardo.err = norm(H.K(end, :) - Kz)/norm(Kz);
R.kit_retardo.rango = min(H.rango);
fprintf('--- E5.3 ---\n');
fprintf('Hewer: %d iteraciones; errores: %s\n', R.hewer.iter, sprintf('%.1e ', R.hewer.err));
for i = 1:numel(R.ql_lineal)
    fprintf('Q-learning lineal N = %3d: error final %.1e, rango %d, muestras hasta 1e-6: %g\n', ...
        R.ql_lineal(i).N, R.ql_lineal(i).err(end), min(R.ql_lineal(i).rango), R.ql_lineal(i).muestras_tol);
end
fprintf('muestras_convergencia = %d (N = %d por iteración)\n', R.muestras_convergencia, R.N_optimo);
fprintf('20 semillas, N = 15: mediana %g, máx %g; N = 30: mediana %g, máx %g\n', ...
    median(R.rep_N15), max(R.rep_N15), median(R.rep_N30), max(R.rep_N30));
fprintf('Sin exploración: rango %d de %d\n', R.sin_exploracion.rango, 15);
for i = 1:numel(R.ql_retardo)
    fprintf('Con retardo (p = 21) N = %3d: error final %.1e, rango %d, muestras hasta 1e-6: %g\n', ...
        R.ql_retardo(i).N, R.ql_retardo(i).err(end), min(R.ql_retardo(i).rango), R.ql_retardo(i).muestras_tol);
end
for i = 1:numel(R.kit)
    fprintf('Kit no lineal, sig = %.1f V: error relativo K = %.2e (rango %d)\n', R.kit(i).sig, R.kit(i).err, R.kit(i).rango);
end
fprintf('Kit no lineal con retardo (p = 21): error relativo Kz = %.2e\n', R.kit_retardo.err);
fprintf('K_qlearning = [%s]\nK_dare      = [%s]\n', num2str(R.K_qlearning, 7), num2str(Ka, 7));
end

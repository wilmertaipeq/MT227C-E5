function R = e5_1_muestreo()
%E5_1_MUESTREO Inciso E5.1: costo muestreado exacto (Van Loan) y barrido de Ts.
%   Para Ts entre 0.5 y 40 ms se comparan, con el mismo costo continuo
%   J = int (x'Q0x + R0 u^2) dt evaluado exactamente con Van Loan + Lyapunov:
%     (a) DARE con el costo exacto (Qd, Nd, Rd);
%     (b) DARE con la aproximación (Q0 Ts, R0 Ts), sin término cruzado;
%     (c) ganancia continua K0 emulada con retención de orden cero.
%   Covarianza inicial declarada: X0 = x0 x0', x0 = [0 0.05 0 0]' (condición inicial de C1).
%   Además: controlabilidad del par muestreado (prueba PBH) y contraejemplo (oscilador).
config_rutas();
p = parametros_qube(); d = diseno_base_qube();
[A, B] = lineal_qube(p);
Q0 = d.Q0; R0 = d.R0; K0 = d.K0; P0 = d.P0;
x0 = [0; 0.05; 0; 0]; X0 = x0*x0';
Jc = trace(P0*X0);                                     % óptimo continuo
Ts = unique([logspace(log10(0.5e-3), log10(40e-3), 57), 2e-3]);
nT = numel(Ts);
[Ja, Jb, Jc_em, rho_a, rho_b, rho_c, res_a, dif_hewer, pbh, rk] = deal(nan(1, nT));
Ka = nan(nT, 4); Kb = Ka;
for i = 1:nT
    [Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, Q0, R0, Ts(i));
    W = @(K) Qd - Nd*K - K'*Nd' + K'*Rd*K;             % costo exacto de etapa con u = -Kx
    % (a) costo exacto
    [Pa, Ka(i, :), inf_a] = dare_sda(Ad, Bd, Qd, Rd, Nd);
    res_a(i) = inf_a.residuo;
    [Ja(i), ~, rho_a(i)] = costo_lazo(Ad - Bd*Ka(i, :), W(Ka(i, :)), X0);
    % (b) aproximación Q0 Ts, R0 Ts
    [~, Kb(i, :)] = dare_sda(Ad, Bd, Q0*Ts(i), R0*Ts(i), zeros(4, 1));
    [Jb(i), ~, rho_b(i)] = costo_lazo(Ad - Bd*Kb(i, :), W(Kb(i, :)), X0);
    % (c) ganancia continua emulada
    [Jc_em(i), ~, rho_c(i)] = costo_lazo(Ad - Bd*K0, W(K0), X0);
    % segundo camino para (a): iteración de Hewer desde una ganancia estabilizante
    if rho_c(i) < 1, Kini = K0; else, Kini = Kb(i, :); end
    if max(abs(eig(Ad - Bd*Kini))) < 1
        [~, Kh] = dare_hewer(Ad, Bd, Qd, Rd, Nd, Kini);
        dif_hewer(i) = norm(Kh - Ka(i, :))/norm(Ka(i, :));
    end
    % controlabilidad: prueba PBH normalizada en los autovalores de Ad
    lam = eig(Ad); m = inf;
    for l = 1:numel(lam)
        m = min(m, min(svd([lam(l)*eye(4) - Ad, Bd/norm(Bd)])));
    end
    pbh(i) = m;
    rk(i) = rank(ctrb_(Ad, Bd));
    % comprobación: el costo de (a) es x0' Pa x0
    if abs(Ja(i) - x0'*Pa*x0) > 1e-9*Ja(i), warning('E5.1: costo (a) inconsistente en Ts = %g', Ts(i)); end
end
i2 = find(abs(Ts - 2e-3) < 1e-12);
R.Ts = Ts; R.Ja = Ja; R.Jb = Jb; R.Jc_em = Jc_em; R.Jcont = Jc;
R.rho_a = rho_a; R.rho_b = rho_b; R.rho_c = rho_c; R.Ka = Ka; R.Kb = Kb;
R.residuo_max = max(res_a); R.dif_hewer_max = max(dif_hewer);
R.pbh = pbh; R.rango = rk;
R.Ts2.Ja = Ja(i2); R.Ts2.Jb = Jb(i2); R.Ts2.Jc = Jc_em(i2);
R.Ts2.inc_a = Ja(i2)/Jc - 1; R.Ts2.inc_b = Jb(i2)/Jc - 1; R.Ts2.inc_c = Jc_em(i2)/Jc - 1;
R.Ts2.Ka = Ka(i2, :);
R.orden_ok = all(Ja <= Jb*(1 + 1e-12) | ~isfinite(Jb)) && all(Ja <= Jc_em*(1 + 1e-12) | ~isfinite(Jc_em));
R.orden_b_c = all(Jb <= Jc_em | ~isfinite(Jc_em));
inest = find(rho_c >= 1, 1); if isempty(inest), R.Ts_inestable_c = []; else, R.Ts_inestable_c = Ts(inest); end
inest = find(rho_b >= 1, 1); if isempty(inest), R.Ts_inestable_b = []; else, R.Ts_inestable_b = Ts(inest); end
% Límite de pequeño Ts: (J - Jc)/Jc frente a Ts (pendiente en escala log-log)
sel = Ts <= 4e-3;
pa = polyfit(log(Ts(sel)), log(Ja(sel)/Jc - 1), 1); pc = polyfit(log(Ts(sel)), log(Jc_em(sel)/Jc - 1), 1);
pb = polyfit(log(Ts(sel)), log(Jb(sel)/Jc - 1), 1);
R.pendiente = [pa(1), pb(1), pc(1)];

% ---------- verificación independiente por simulación fina del lazo muestreado ----------
% planta lineal continua integrada con expm en 200 subpasos por periodo; costo por trapecios
Tv = [2e-3, 10e-3, 30e-3]; R.verif = [];
for i = 1:numel(Tv)
    [Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, Q0, R0, Tv(i));
    [~, K] = dare_sda(Ad, Bd, Qd, Rd, Nd);
    J_lyap = costo_lazo(Ad - Bd*K, Qd - Nd*K - K'*Nd' + K'*Rd*K, X0);
    J_sim = costo_simulado(A, B, Q0, R0, K, x0, Tv(i), 200, 8);
    R.verif(i, :) = [Tv(i), J_lyap, J_sim, abs(J_sim - J_lyap)/J_lyap];
end
% en el simulador no lineal del kit (estado real, sin ruido): costo de C1 con Ka(2 ms)
L = simular_qube(controlador_lineal(Ka(i2, :)), [], escenario_qube('C1'), struct('ideal', true));
m = metricas_qube(L);
R.J_C1_nolineal = m.J; R.J_C1_lyap = Ja(i2);

% ---------- controlabilidad: contraejemplo con autovalores complejos ----------
w = 10; Ao = [0 1; -w^2 0]; Bo = [0; 1];
To = sort([linspace(0.02, 0.7, 400), pi/w, 2*pi/w]); pbo = nan(size(To));
for i = 1:numel(To)
    [Ado, Bdo] = van_loan_costo(Ao, Bo, eye(2), 1, To(i));
    lam = eig(Ado); mm = inf;
    for l = 1:numel(lam), mm = min(mm, min(svd([lam(l)*eye(2) - Ado, Bdo/max(norm(Bdo), eps)]))); end
    pbo(i) = mm;
end
[Ado, Bdo] = van_loan_costo(Ao, Bo, eye(2), 1, pi/w);
R.gap_ab = (Jb - Ja)./Ja;                    % pérdida de (b) respecto de (a)
R.osc.w = w; R.osc.Ts_patologico = pi/w; R.osc.rango = rank(ctrb_(Ado, Bdo), 1e-9);
R.osc.Ad = Ado; R.osc.Bd = Bdo; R.osc.To = To; R.osc.pbh = pbo;
R.eig_A = eig(A); R.rango_continuo = rank(ctrb_(A, B));

fprintf('--- E5.1 ---\n');
fprintf('J continuo = %.6f; Ts = 2 ms: (a) +%.4f %%  (b) +%.4f %%  (c) +%.4f %%\n', Jc, ...
    100*R.Ts2.inc_a, 100*R.Ts2.inc_b, 100*R.Ts2.inc_c);
fprintf('Orden J(a) <= J(b), J(a) <= J(c) en todo el barrido: %d; J(b) <= J(c): %d\n', R.orden_ok, R.orden_b_c);
fprintf('Pendientes log-log (Ts <= 4 ms): a %.2f  b %.2f  c %.2f\n', R.pendiente);
tb = 'nunca (estable en todo el barrido)'; if ~isempty(R.Ts_inestable_b), tb = sprintf('%.4f ms', 1e3*R.Ts_inestable_b); end
fprintf('(c) inestable desde Ts = %.4f ms; (b): %s\n', 1e3*R.Ts_inestable_c, tb);
fprintf('Residuo DARE máx %.1e; diferencia SDA-Hewer máx %.1e\n', R.residuo_max, R.dif_hewer_max);
fprintf('Verificación por simulación fina: dif. relativa máx %.1e\n', max(R.verif(:, 4)));
fprintf('C1 no lineal (kit, ideal) J = %.6f; Lyapunov J = %.6f\n', R.J_C1_nolineal, R.J_C1_lyap);
fprintf('Rango ctrb mínimo en el barrido = %d; PBH mín = %.2e; oscilador en Ts = pi/w: rango %d\n', ...
    min(rk), min(pbh), R.osc.rango);
end

function C = ctrb_(A, B)
n = size(A, 1); C = B;
for k = 2:n, C = [C, A*C(:, end)]; end
end

function J = costo_simulado(A, B, Q, R, K, x0, Ts, nsub, T)
%COSTO_SIMULADO Costo continuo del lazo muestreado por simulación fina (camino independiente).
h = Ts/nsub; E = expm([A, B; zeros(1, 5)]*h); Ah = E(1:4, 1:4); Bh = E(1:4, 5);
x = x0; J = 0; N = round(T/Ts);
for k = 1:N
    u = -K*x; l1 = x'*Q*x;
    for j = 1:nsub
        xn = Ah*x + Bh*u; l2 = xn'*Q*xn;
        J = J + h/2*(l1 + l2) + R*u^2*h; x = xn; l1 = l2;
    end
end
end

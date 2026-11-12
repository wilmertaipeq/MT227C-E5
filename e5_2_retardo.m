function R = e5_2_retardo()
%E5_2_RETARDO Inciso E5.2: una muestra de retardo en la acción de control.
%   Modelo aumentado exacto s = [x; v], v = u_{k-1} (aumentar_retardo). Para cada Ts:
%   - ganancia sin compensar: Ka(Ts) de la DARE con costo exacto, aplicada con retardo
%     (lazo [Ad Bd; -Ka 0]); se busca el periodo crítico Ts_c con rho = 1;
%   - rediseño: DARE del modelo aumentado con el costo continuo exacto; aumento de costo
%     frente al diseño sin retardo (mismo costo continuo, x0 de C1 y u_{-1} = 0).
%   Verificación: lazo aumentado por Lyapunov frente a la DARE; simulador no lineal del kit
%   con la opción retardo = 1 (estado real) a ambos lados del periodo crítico; escenarios a 2 ms.
config_rutas();
p = parametros_qube(); d = diseno_base_qube();
[A, B] = lineal_qube(p);
Q0 = d.Q0; R0 = d.R0; K0 = d.K0;
x0 = [0; 0.05; 0; 0]; s0 = [x0; 0]; S0 = s0*s0';
Ts = unique([logspace(log10(0.5e-3), log10(40e-3), 57), 2e-3]);
nT = numel(Ts);
[rho_unc, rho_em, J_nd, J_unc, J_aug, J_aug_lyap, rho_aug] = deal(nan(1, nT));
Kz = nan(nT, 5);
for i = 1:nT
    [Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, Q0, R0, Ts(i));
    [Pa, Ka] = dare_sda(Ad, Bd, Qd, Rd, Nd);
    J_nd(i) = x0'*Pa*x0;                                   % sin retardo, diseño óptimo
    [Az, Bz, Qz, Nz, Rz, Wd] = aumentar_retardo(Ad, Bd, Qd, Nd, Rd);
    Au = [Ad, Bd; -Ka, 0];                                 % sin compensar
    [J_unc(i), ~, rho_unc(i)] = costo_lazo(Au, Wd, S0);
    rho_em(i) = max(abs(eig([Ad, Bd; -K0, 0])));           % K0 continua emulada, con retardo
    [Pz, Kz(i, :)] = dare_sda(Az, Bz, Qz, Rz, Nz);         % rediseño con el modelo aumentado
    J_aug(i) = trace((Wd + Pz)*S0);
    [J_aug_lyap(i), ~, rho_aug(i)] = costo_lazo(Az - Bz*Kz(i, :), Wd, S0);   % segundo camino
end
% Periodo crítico por bisección (rho(Ts) - 1 = 0) sobre la primera transición del barrido
k = find(rho_unc >= 1, 1);
if isempty(k)
    R.Ts_critico = []; R.Ts_critico_estado = 'no_encontrado';
else
    f = @(T) rho_retardo(A, B, Q0, R0, T) - 1;
    a = Ts(k - 1); b = Ts(k);
    for it = 1:60
        c = (a + b)/2;
        if f(c) >= 0, b = c; else, a = c; end
    end
    R.Ts_critico = (a + b)/2; R.Ts_critico_estado = 'ok';
end
k = find(rho_em >= 1, 1);
if isempty(k), R.Ts_critico_K0 = []; else
    f = @(T) max(abs(eig(emul(A, B, K0, T)))) - 1; a = Ts(k - 1); b = Ts(k);
    for it = 1:60, c = (a + b)/2; if f(c) >= 0, b = c; else, a = c; end, end
    R.Ts_critico_K0 = (a + b)/2;
end
i2 = find(abs(Ts - 2e-3) < 1e-12);
R.Ts = Ts; R.rho_unc = rho_unc; R.rho_em = rho_em; R.rho_aug = rho_aug;
R.J_nd = J_nd; R.J_unc = J_unc; R.J_aug = J_aug; R.Kz = Kz;
R.dif_aug_lyap = max(abs(J_aug_lyap - J_aug)./J_aug);
R.Ts2.Kz = Kz(i2, :); R.Ts2.J_nd = J_nd(i2); R.Ts2.J_unc = J_unc(i2); R.Ts2.J_aug = J_aug(i2);
R.Ts2.inc_aug = J_aug(i2)/J_nd(i2) - 1; R.Ts2.inc_unc = J_unc(i2)/J_nd(i2) - 1;
R.Ts2.rho_unc = rho_unc(i2);
R.inc_aug = J_aug./J_nd - 1; R.inc_unc = J_unc./J_nd - 1;

% ---------- verificación en el simulador no lineal del kit (estado real, retardo = 1) ----------
R.sim = struct('Ts', {}, 'rho', {}, 'exito', {}, 'max_theta', {}, 'max_alpha_final', {}, 'max_uc', {});
if ~isempty(R.Ts_critico)
    for fac = [0.9, 1.1]
        T = fac*R.Ts_critico;
        pT = parametros_qube('Ts', T);
        [Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, Q0, R0, T);
        [~, Ka] = dare_sda(Ad, Bd, Qd, Rd, Nd);
        esc = escenario_qube('C1', [], pT); esc.x0 = [0; 0.01; 0; 0]; esc.T = 5;
        L = simular_qube(controlador_lineal(Ka), [], esc, struct('ideal', true, 'retardo', 1));
        m = metricas_qube(L);
        R.sim(end+1) = struct('Ts', T, 'rho', max(abs(eig([Ad, Bd; -Ka, 0]))), 'exito', m.exito, ...
            'max_theta', m.max_theta, 'max_alpha_final', abs(L.x(end, 2)), 'max_uc', m.max_uc);
    end
end
% ---------- escenarios a 2 ms con retardo (estimador base, ruido, cuantización) ----------
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, Q0, R0, 2e-3);
[~, Ka2] = dare_sda(Ad, Bd, Qd, Rd, Nd);
est = estimador_base(d);
nom = {'C1', 'C2', 'C3', 'C3b'};
for i = 1:numel(nom)
    esc = escenario_qube(nom{i});
    m0 = metricas_qube(simular_qube(controlador_lineal(Ka2), est, esc, struct('semilla', 1)));
    m1 = metricas_qube(simular_qube(controlador_lineal(Ka2), est, esc, struct('semilla', 1, 'retardo', 1)));
    m2 = metricas_qube(simular_qube(ctrl_retardo(Kz(i2, :), p.Vmax), est, esc, struct('semilla', 1, 'retardo', 1)));
    R.esc.(esc.nombre) = struct('J_sin_retardo', m0.J, 'J_retardo_sin_comp', m1.J, 'J_retardo_redisenado', m2.J, ...
        'exito', [m0.exito, m1.exito, m2.exito], 'max_uc', [m0.max_uc, m1.max_uc, m2.max_uc], ...
        'max_theta', [m0.max_theta, m1.max_theta, m2.max_theta]);
end
fprintf('--- E5.2 ---\n');
fprintf('Ts crítico (ganancia DARE sin compensar, retardo 1 muestra) = %.4f ms\n', 1e3*R.Ts_critico);
fprintf('Ts crítico (K0 continua emulada con retardo) = %.4f ms\n', 1e3*R.Ts_critico_K0);
fprintf('Ts = 2 ms: rho sin compensar = %.5f; J sin retardo %.6f, retardo sin comp. %.6f (+%.3f %%), rediseño %.6f (+%.3f %%)\n', ...
    R.Ts2.rho_unc, R.Ts2.J_nd, R.Ts2.J_unc, 100*R.Ts2.inc_unc, R.Ts2.J_aug, 100*R.Ts2.inc_aug);
fprintf('Kz(2 ms) = [%s]\n', num2str(R.Ts2.Kz, 6));
fprintf('Diferencia DARE aumentada vs Lyapunov del lazo: %.1e\n', R.dif_aug_lyap);
for i = 1:numel(R.sim)
    fprintf('Simulador kit, Ts = %.3f ms (rho %.4f): éxito %d, max|theta| %.3f, |alpha_final| %.2e\n', ...
        1e3*R.sim(i).Ts, R.sim(i).rho, R.sim(i).exito, R.sim(i).max_theta, R.sim(i).max_alpha_final);
end
for i = 1:numel(nom)
    e = R.esc.(strrep(nom{i}, 'C3B', 'C3b'));
    fprintf('%-4s J: sin retardo %.5f | retardo sin comp. %.5f | rediseño %.5f ; éxito %s\n', nom{i}, ...
        e.J_sin_retardo, e.J_retardo_sin_comp, e.J_retardo_redisenado, mat2str(e.exito));
end
end

function r = rho_retardo(A, B, Q0, R0, T)
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, Q0, R0, T);
[~, Ka] = dare_sda(Ad, Bd, Qd, Rd, Nd);
r = max(abs(eig([Ad, Bd; -Ka, 0])));
end

function M = emul(A, B, K0, T)
[Ad, Bd] = van_loan_costo(A, B, eye(4), 1, T);
M = [Ad, Bd; -K0, 0];
end

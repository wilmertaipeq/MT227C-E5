function R = e5_5_seguridad()
%E5_5_SEGURIDAD Inciso E5.5: seguridad del aprendizaje y comparación con identificación + DARE.
%   1) Costo acumulado durante la exploración del experimento seguro (política fija K0 +
%      exploración, 5 s, 20 semillas): diferencia frente a la misma política sin exploración
%      con el mismo ruido, y predicción analítica  E[dJ] = N sig^2 (Bd' P_K0 Bd + Rd).
%   2) Violaciones de restricciones (|theta| > pi/2, |u_c| > Vmax) en ese experimento.
%   3) Aprendizaje en línea (on-policy) con datos realistas: se despliega cada política
%      aprendida; se registran inestabilidad, violaciones y costo.
%   4) Comparación Q-learning frente a identificación + DARE con los MISMOS datos (lotes de E5.4)
%      y, sin ruido, número de muestras que necesita cada uno.
raiz = config_rutas();
p = parametros_qube(); d = diseno_base_qube();
[A, B] = lineal_qube(p);
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, d.Q0, d.R0, p.Ts);
W = [Qd, Nd; Nd', Rd];
[~, Ka] = dare_sda(Ad, Bd, Qd, Rd, Nd);
K0 = d.K0; T = 5; S = 20;
x0 = [0; 0.05; 0; 0]; X0 = x0*x0';
Wk = @(K) Qd - Nd*K - K'*Nd' + K'*Rd*K;
Jopt = costo_lazo(Ad - Bd*Ka, Wk(Ka), X0);
subopt = @(K) costo_lazo(Ad - Bd*K, Wk(K), X0)/Jopt - 1;
load(fullfile(raiz, 'cache', 'e5_4_lotes.mat'), 'C');
sigs = C.sigs;
% 1) líneas base sin exploración (mismas semillas de ruido)
Jb0 = nan(1, S); Jba = Jb0;
for s = 1:S
    D = experimento_exploracion(K0, 0, s, T); Z = [D.X, D.U]; Jb0(s) = sum(sum((Z*W).*Z, 2));
    D = experimento_exploracion(Ka, 0, s, T); Z = [D.X, D.U]; Jba(s) = sum(sum((Z*W).*Z, 2));
end
Acl = Ad - Bd*K0; PK0 = dlyap_propio(Acl, Wk(K0));
Nexp = size(C.K, 3); Nmuestras = round(T/p.Ts) - 1;
R.dJ = C.J_exp - Jb0;                                 % sig x semilla
R.dJ_media = mean(R.dJ, 2)'; R.dJ_desv = std(R.dJ, 0, 2)';
R.dJ_teorico = Nmuestras*sigs.^2*(Bd'*PK0*Bd + Rd);
R.J_base_K0 = mean(Jb0); R.J_base_Ka = mean(Jba);
R.J_exp_media = mean(C.J_exp, 2)';
R.sigs = sigs;
% 2) violaciones en el experimento seguro
R.viol_theta = sum(C.viol, 2)'; R.max_theta = max(C.max_theta, [], 2)';
R.frac_sat_media = mean(C.frac_sat, 2)'; R.max_u = max(C.max_u, [], 2)';
ia = find(sigs == 2);
R.costo_exploracion = R.dJ_media(ia);                  % configuración de referencia: sig = 2 V, 5 s
R.costo_exploracion_rel = R.costo_exploracion/R.J_base_K0;

% 3) aprendizaje en línea (se despliega cada política aprendida)
conf = {struct('metodo', 'ls', 'N', 500, 'nit', 5), struct('metodo', 'iv', 'N', 500, 'nit', 5), ...
        struct('metodo', 'iv', 'N', 2500, 'nit', 3)};
R.linea = struct('metodo', {}, 'N', {}, 'err', {}, 'inestable', {}, 'violacion', {}, 't_violacion', {}, ...
                 'frac_sat', {}, 'J_aprendizaje', {});
for ic = 1:numel(conf)
    cf = conf{ic}; ns = 10;
    [err, ines, vio, tv, fs, Jl] = deal(nan(1, ns));
    for s = 1:ns
        o = struct('N', cf.N, 'nit', cf.nit, 'sig', 2, 'semilla', 200 + s, 'Ts', p.Ts, 'metodo', cf.metodo, 'cte', true);
        c = ctrl_qlearning(K0, W, o);
        esc = escenario_qube('C1'); esc.x0 = zeros(4, 1); esc.T = (cf.N*cf.nit + 250)*p.Ts;
        L = simular_qube(c, estimador_base(d), esc, struct('semilla', s));
        H = ql_registro(c, L, true);
        Kf = H.K(end, :);
        err(s) = norm(Kf - Ka)/norm(Ka);
        ines(s) = ~isfinite(subopt(Kf));
        v = find(abs(L.x(:, 1)) > p.theta_max, 1);
        vio(s) = ~isempty(v); if ~isempty(v), tv(s) = L.t(v); end
        fs(s) = mean(abs(L.uc) > p.Vmax);
        n = numel(L.u); Z = [L.x(1:n, :), L.u]; Jl(s) = sum(sum((Z*W).*Z, 2));
    end
    R.linea(end+1) = struct('metodo', cf.metodo, 'N', cf.N, 'err', err, 'inestable', ines, 'violacion', vio, ...
        't_violacion', tv, 'frac_sat', fs, 'J_aprendizaje', Jl);
end

% 4) comparación con los mismos datos (lotes de E5.4, N máximo): Q-IV frente a ID
R.comp.sigs = sigs;
for a = 1:numel(sigs)
    for m = [2, 4]                                     % 2: Q-IV (x_hat), 4: ID (x_hat)
        Ks = squeeze(C.K(a, :, end, m, :));
        e = sqrt(sum((Ks - Ka).^2, 2))/norm(Ka);
        so = arrayfun(@(i) subopt(Ks(i, :)), 1:S);
        R.comp.err_med(a, m/2) = median(e);
        R.comp.inestables(a, m/2) = sum(~isfinite(so));
        R.comp.subopt_med(a, m/2) = median(so);
    end
end
% sin ruido: muestras necesarias (modelo lineal exacto): ID necesita n + m = 5; Q-learning 45 (E5.3)
rng(5, 'twister'); x = x0; X = []; U = []; Xn = [];
for k = 1:5
    u = -K0*x + 0.5*randn; xn = Ad*x + Bd*u; X(k, :) = x'; U(k, 1) = u; Xn(k, :) = xn'; x = xn;
end
Kid5 = ident_dare(X, U, Xn, Qd, Rd, Nd);
R.id_sin_ruido_5muestras = norm(Kid5 - Ka)/norm(Ka);
fprintf('--- E5.5 ---\n');
fprintf('Costo base 5 s sin exploración: K0 %.4f, Ka %.4f\n', R.J_base_K0, R.J_base_Ka);
for a = 1:numel(sigs)
    fprintf('sig = %.1f V: dJ = %.4f +- %.4f (teórico %.4f); max|theta| %.3f rad; sat %.2f %%; violaciones %d\n', ...
        sigs(a), R.dJ_media(a), R.dJ_desv(a), R.dJ_teorico(a), R.max_theta(a), 100*R.frac_sat_media(a), R.viol_theta(a));
end
fprintf('costo_exploracion (sig = 2 V, 5 s) = %.4f (%.1f veces el costo base)\n', R.costo_exploracion, R.costo_exploracion_rel);
for i = 1:numel(R.linea)
    l = R.linea(i);
    fprintf('En línea %s N = %d: error mediano %.3f, inestables %d/10, violaciones %d/10, sat media %.2f %%\n', ...
        l.metodo, l.N, median(l.err), sum(l.inestable), sum(l.violacion), 100*mean(l.frac_sat));
end
fprintf('Mismos datos (N = 2499): error mediano Q-IV / ID por sig: %s\n', mat2str(R.comp.err_med, 3));
fprintf('Inestables Q-IV / ID: %s\n', mat2str(R.comp.inestables));
fprintf('ID sin ruido con 5 muestras: error %.1e\n', R.id_sin_ruido_5muestras);
end

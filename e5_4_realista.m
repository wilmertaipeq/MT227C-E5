function R = e5_4_realista(regenerar)
%E5_4_REALISTA Inciso E5.4: aprendizaje con datos realistas (mediciones cuantizadas,
%   velocidades estimadas con el filtro base, ruido de par) y sesgo por errores en las variables.
%   Experimento seguro (experimento_exploracion): K0 + exploración gaussiana, 5 s, desde el
%   equilibrio; 20 semillas (ruido s, exploración 100 + s) por amplitud sig en {0.5, 1, 2, 4} V.
%   Con los MISMOS datos se aprende con:
%     Q-LS   : mínimos cuadrados ordinarios sobre Bellman (Bradtke et al.), datos x_hat
%     Q-IV   : variables instrumentales (LSTD-Q) + columna constante, datos x_hat
%     Q-IV*  : ídem con el estado real x (aísla el efecto del ruido de proceso)
%     ID     : identificación por mínimos cuadrados + DARE (equivalencia cierta), x_hat (E5.5)
%     ID*    : ídem con x real
%     Q-LS*  : Q-LS con el estado real (muestra que el fallo de LS no se debe solo a x_hat)
%   Sesgo = media sobre semillas de K - Ka; dispersión = desviación estándar.
%   El aprendizaje en línea con datos realistas se estudia en E5.5 (seguridad).
%   Los lotes se guardan en cache/e5_4_lotes.mat (regenerar = true los recalcula).
if nargin < 1, regenerar = false; end
raiz = config_rutas();
p = parametros_qube(); d = diseno_base_qube();
[A, B] = lineal_qube(p);
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, d.Q0, d.R0, p.Ts);
W = [Qd, Nd; Nd', Rd];
[~, Ka] = dare_sda(Ad, Bd, Qd, Rd, Nd);
K0 = d.K0; x0 = [0; 0.05; 0; 0]; X0 = x0*x0';
Wk = @(K) Qd - Nd*K - K'*Nd' + K'*Rd*K;
Jopt = costo_lazo(Ad - Bd*Ka, Wk(Ka), X0);
subopt = @(K) costo_lazo(Ad - Bd*K, Wk(K), X0)/Jopt - 1;
sigs = [0.5, 1, 2, 4]; S = 20; T = 5; Ns = [500, 1000, 2499];
metodos = {'Q-LS', 'Q-IV', 'Q-IV*', 'ID', 'ID*', 'Q-LS*'};
arch = fullfile(raiz, 'cache', 'e5_4_lotes.mat');
if ~regenerar && exist(arch, 'file')
    load(arch, 'C');
else
    C = struct();
    C.K = nan(numel(sigs), S, numel(Ns), numel(metodos), 4);
    C.max_theta = nan(numel(sigs), S); C.frac_sat = C.max_theta; C.viol = C.max_theta; C.max_u = C.max_theta;
    C.J_exp = C.max_theta;
    for a = 1:numel(sigs)
        for s = 1:S
            D = experimento_exploracion(K0, sigs(a), s, T);
            C.max_theta(a, s) = D.max_theta; C.frac_sat(a, s) = D.frac_sat;
            C.viol(a, s) = D.viol; C.max_u(a, s) = D.max_u;
            Z = [D.X, D.U]; C.J_exp(a, s) = sum(sum((Z*W).*Z, 2));        % costo real acumulado
            for b = 1:numel(Ns)
                n = Ns(b); i = 1:n;
                C.K(a, s, b, 1, :) = ql_lote(D.Xh(i, :), D.U(i), D.Xhn(i, :), W, K0, 8, 'ls', false);
                C.K(a, s, b, 2, :) = ql_lote(D.Xh(i, :), D.U(i), D.Xhn(i, :), W, K0, 8, 'iv', true);
                C.K(a, s, b, 3, :) = ql_lote(D.X(i, :), D.U(i), D.Xn(i, :), W, K0, 8, 'iv', true);
                C.K(a, s, b, 4, :) = ident_dare(D.Xh(i, :), D.U(i), D.Xhn(i, :), Qd, Rd, Nd);
                C.K(a, s, b, 5, :) = ident_dare(D.X(i, :), D.U(i), D.Xn(i, :), Qd, Rd, Nd);
                C.K(a, s, b, 6, :) = ql_lote(D.X(i, :), D.U(i), D.Xn(i, :), W, K0, 8, 'ls', false);
            end
        end
        fprintf('E5.4: lotes con sig = %.1f V listos\n', sigs(a));
    end
    C.semillas_ruido = 1:S; C.semillas_exploracion = 100 + (1:S); C.sigs = sigs; C.Ns = Ns;
    save('-v7', arch, 'C');
end
% ---------- resumen ----------
R.sigs = sigs; R.Ns = Ns; R.metodos = metodos; R.S = S; R.Ka = Ka;
nm = numel(metodos);
[R.err_med, R.err_p90, R.sesgo_rel, R.disp_rel, R.subopt_med, R.inestables] = deal(nan(numel(sigs), numel(Ns), nm));
R.sesgo_comp = nan(numel(sigs), nm, 4);                  % por componente, con N máximo
for a = 1:numel(sigs)
    for b = 1:numel(Ns)
        for m = 1:nm
            Ks = squeeze(C.K(a, :, b, m, :));           % S x 4
            e = sqrt(sum((Ks - Ka).^2, 2))/norm(Ka);
            R.err_med(a, b, m) = median(e);
            R.err_p90(a, b, m) = prctile_(e, 90);
            mu = mean(Ks, 1); sd = std(Ks, 0, 1);
            R.sesgo_rel(a, b, m) = norm(mu - Ka)/norm(Ka);
            R.disp_rel(a, b, m) = norm(sd)/norm(Ka);
            so = arrayfun(@(i) subopt(Ks(i, :)), 1:S);
            R.subopt_med(a, b, m) = median(so);
            R.inestables(a, b, m) = sum(~isfinite(so));
            if b == numel(Ns), R.sesgo_comp(a, m, :) = (mu - Ka)./abs(Ka); end
        end
    end
end
R.max_theta = max(C.max_theta, [], 2)'; R.frac_sat = mean(C.frac_sat, 2)';
R.viol = sum(C.viol, 2)'; R.max_u = max(C.max_u, [], 2)';
R.J_exp = C.J_exp;
% ganancia de referencia para "datos realistas": Q-IV, sig = 2 V, N máximo, mediana por componente
ia = find(sigs == 2); R.K_realista = median(squeeze(C.K(ia, :, end, 2, :)), 1);
R.err_K_realista = norm(R.K_realista - Ka)/norm(Ka);

fprintf('--- E5.4 ---\n');
fprintf('Error relativo mediano de K (N = %d muestras), filas sig = %s V\n', Ns(end), mat2str(sigs));
fprintf('%-6s', ''); fprintf('%10s', metodos{:}); fprintf('\n');
for a = 1:numel(sigs)
    fprintf('%-6.1f', sigs(a)); fprintf('%10.3f', squeeze(R.err_med(a, end, :))); fprintf('\n');
end
fprintf('Sesgo relativo |media(K) - Ka|/|Ka| (N máx):\n');
for a = 1:numel(sigs)
    fprintf('%-6.1f', sigs(a)); fprintf('%10.3f', squeeze(R.sesgo_rel(a, end, :))); fprintf('\n');
end
fprintf('Subóptimo mediano J(K)/J(Ka) - 1 (N máx):\n');
for a = 1:numel(sigs)
    fprintf('%-6.1f', sigs(a)); fprintf('%10.2e', squeeze(R.subopt_med(a, end, :))); fprintf('\n');
end
fprintf('Sesgo por componente Q-IV (sig = 2): %s\n', mat2str(squeeze(R.sesgo_comp(ia, 2, :))', 3));
fprintf('Sesgo por componente Q-IV* (sig = 2): %s\n', mat2str(squeeze(R.sesgo_comp(ia, 3, :))', 3));
fprintf('K realista (Q-IV, sig = 2 V, mediana) = [%s], error %.3f\n', num2str(R.K_realista, 6), R.err_K_realista);
end

function q = prctile_(v, pc)
v = sort(v(:)); k = max(1, ceil(pc/100*numel(v))); q = v(k);
end

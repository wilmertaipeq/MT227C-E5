function M = modelo_verificacion()
%MODELO_VERIFICACION Verificación del modelo propio (OE1 de la guía).
%   1) linealización analítica propia frente a lineal_qube del kit;
%   2) frente al jacobiano numérico del modelo no lineal propio y del kit;
%   3) frente a la deducción simbólica independiente (datos/modelo_simbolico.json, sympy);
%   4) dinámica no lineal propia frente a modelo_qube en 2000 estados aleatorios;
%   5) modelo de 5 estados, polo eléctrico y justificación de la reducción a 4 estados.
raiz = config_rutas();
p = parametros_qube();
[A, B, A5, B5] = lineal_propio(p);
[Ak, Bk, A5k, B5k] = lineal_qube(p);
er = @(X, Y) norm(X - Y, 'fro')/norm(Y, 'fro');
M.err_kit = struct('A', er(A, Ak), 'B', er(B, Bk), 'A5', er(A5, A5k), 'B5', er(B5, B5k));
% jacobianos numéricos (diferencias centradas, h = 1e-6)
[Aj, Bj] = jacobiano_num(@(x, u) modelo_propio(x, u, p), zeros(4, 1), 0);
[Aj5, Bj5] = jacobiano_num(@(x, u) modelo_propio(x, u, p, 5), zeros(5, 1), 0, 1e-7);
[Ajk, Bjk] = jacobiano_num(@(x, u) modelo_qube(x, u, p), zeros(4, 1), 0);
M.err_jac = struct('A', er(Aj, A), 'B', er(Bj, B), 'A5', er(Aj5, A5), 'B5', er(Bj5, B5), ...
                   'A_kit', er(Ajk, A), 'B_kit', er(Bjk, B));
% deducción simbólica (python/deduccion_modelo.py)
arch = fullfile(raiz, 'datos', 'modelo_simbolico.json');
if exist(arch, 'file')
    s = jsondecode(fileread(arch));
    M.err_simb = struct('A', er(s.A, A), 'B', er(s.B(:), B), 'A5', er(s.A5, A5), 'B5', er(s.B5(:), B5));
else
    M.err_simb = [];
end
% dinámica no lineal y matriz de masa en estados aleatorios
rng(2026, 'twister'); nmax = 0; mmax = 0;
for i = 1:2000
    x = [pi*(2*rand - 1); pi*(2*rand - 1); 20*(2*rand - 1); 20*(2*rand - 1)];
    u = 20*(2*rand - 1);
    f1 = modelo_propio(x, u, p); f2 = modelo_qube(x, u, p);
    nmax = max(nmax, norm(f1 - f2)/max(norm(f2), 1));
end
M.err_nolineal = nmax;
% regla de signos y autovalores
M.B3 = B(3); M.B4 = B(4); M.regla_signos = B(3) > 0 && B(4) > 0;
M.eig_A = sort(eig(A));
M.eig_A5 = sort(eig(A5));
M.polo_electrico = min(real(M.eig_A5));                  % el más rápido
M.Rm_sobre_Lm = -p.Rm/p.Lm;
ev5 = M.eig_A5; ev5(abs(ev5 - M.polo_electrico) < 1e-9) = [];
M.dif_polos_mecanicos = max(abs(sort(ev5) - M.eig_A)./max(abs(M.eig_A), 1));
M.tau_electrica = -1/M.polo_electrico;
M.ok = max([struct2array_(M.err_kit), struct2array_(M.err_jac)]) < 1e-6 && M.regla_signos;
fprintf('--- Verificación del modelo propio ---\n');
fprintf('Propio vs kit: A %.2e  B %.2e  A5 %.2e  B5 %.2e\n', M.err_kit.A, M.err_kit.B, M.err_kit.A5, M.err_kit.B5);
fprintf('Propio vs jacobiano numérico propio: A %.2e  B %.2e  A5 %.2e  B5 %.2e\n', ...
    M.err_jac.A, M.err_jac.B, M.err_jac.A5, M.err_jac.B5);
fprintf('Propio vs jacobiano numérico del kit: A %.2e  B %.2e\n', M.err_jac.A_kit, M.err_jac.B_kit);
if ~isempty(M.err_simb)
    fprintf('Propio vs deducción simbólica (sympy): A %.2e  B %.2e  A5 %.2e\n', M.err_simb.A, M.err_simb.B, M.err_simb.A5);
end
fprintf('No lineal propio vs kit (2000 estados): %.2e\n', M.err_nolineal);
fprintf('Regla de signos: B3 = %.4f, B4 = %.4f\n', M.B3, M.B4);
fprintf('Polo eléctrico = %.1f rad/s (tau = %.3f ms); polos mecánicos cambian %.2e (relativo)\n', ...
    M.polo_electrico, 1e3*M.tau_electrica, M.dif_polos_mecanicos);
end

function v = struct2array_(s)
c = struct2cell(s); v = [c{:}];
end

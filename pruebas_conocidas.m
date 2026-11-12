function T = pruebas_conocidas()
%PRUEBAS_CONOCIDAS Pruebas con respuesta conocida del encargo E5 (sección 3.5 de la guía),
%   más dos pruebas propias de las herramientas (Van Loan y doblamiento frente a Hewer).
%   Caso escalar: x+ = 1.5 x + u, Q = R = 1, x0 = 1.
config_rutas();
T = struct('nombre', {}, 'esperado', {}, 'obtenido', {}, 'error', {}, 'tol', {}, 'ok', {});
add = @(T, nom, esp, obt, tol) [T, struct('nombre', nom, 'esperado', esp, 'obtenido', obt, ...
    'error', abs(obt - esp)/max(abs(esp), eps), 'tol', tol, 'ok', abs(obt - esp)/max(abs(esp), eps) <= tol)];
a = 1.5; b = 1; q = 1; r = 1;
% 1. DARE escalar por doblamiento (SDA) y por iteración de Hewer
[P, K] = dare_sda(a, b, q, r);
T = add(T, 'P (DARE, doblamiento)', 2.63020, P, 5e-6);
T = add(T, 'K (DARE, doblamiento)', 1.08680, K, 5e-6);
[P2, K2] = dare_hewer(a, b, q, r, 0, 1.0);
T = add(T, 'P (Hewer, K0 = 1)', 2.63020, P2, 5e-6);
% raíz analítica: P^2 - (a^2 - 1 + q) P - q = 0 con r = 1, b = 1 -> P = (2.25 + sqrt(2.25^2 + 4))/2
Pex = ((a^2 - 1 + q) + sqrt((a^2 - 1 + q)^2 + 4*q))/2;
T = add(T, 'P (doblamiento vs raíz exacta)', Pex, P, 1e-13);
% 2. Misma ganancia con una muestra de retardo: s = [x; u_{k-1}], s+ = [a 1; -K 0] s
rho = max(abs(eig([a, b; -K, 0])));
T = add(T, 'radio espectral con retardo (inestable)', 1.04250, rho, 5e-6);
% 3. Diseño aumentado (Q sobre x, R sobre la u decidida), u_{-1} = 0: J = s0' Pz s0
Az = [a, b; 0, 0]; Bz = [0; 1];
[Pz, Kz] = dare_sda(Az, Bz, diag([q, 0]), r);
s0 = [1; 0];
J = s0'*Pz*s0;
T = add(T, 'costo del diseño aumentado', 6.91795, J, 5e-6);
% verificación por simulación directa del costo (200 pasos)
s = s0; Js = 0;
for k = 1:200, u = -Kz*s; Js = Js + q*s(1)^2 + r*u^2; s = Az*s + Bz*u; end
T = add(T, 'costo aumentado por simulación', J, Js, 1e-10);
% 4. Q-learning sobre el caso escalar, sin ruido: converge a la K de la DARE (< 1e-6)
R = ql_lineal(a, b, diag([q, r]), 1.0, 10, 12, 1.0, 1, 11, 'ls', K);
T = add(T, 'Q-learning escalar: K', K, R.Kfin, 1e-6);
% 5. Herramienta: Van Loan frente a cuadratura numérica en un sistema de prueba
A = [0 1; -4 -0.4]; B = [0; 1]; Q = diag([2, 0.5]); Rr = 0.3; Ts = 0.05;
[~, ~, Qd, Nd, Rd] = van_loan_costo(A, B, Q, Rr, Ts);
F = [A, B; 0 0 0]; W = blkdiag(Q, Rr);
f = @(s) reshape(expm(F'*s)*W*expm(F*s), [], 1);
sg = linspace(0, Ts, 2001); I = zeros(9, 1);
for i = 1:numel(sg) - 1                                  % Simpson compuesto
    h = sg(i+1) - sg(i);
    I = I + h/6*(f(sg(i)) + 4*f((sg(i) + sg(i+1))/2) + f(sg(i+1)));
end
I = reshape(I, 3, 3);
T = add(T, 'Van Loan vs cuadratura (||Wd||)', norm(I, 'fro'), norm([Qd Nd; Nd' Rd], 'fro'), 1e-10);
fprintf('--- Pruebas con respuesta conocida (E5) ---\n');
for i = 1:numel(T)
    fprintf('[%s] %-42s esperado %.6f  obtenido %.6f  error rel. %.1e\n', ...
        ifelse(T(i).ok, 'OK', 'FALLA'), T(i).nombre, T(i).esperado, T(i).obtenido, T(i).error);
end
fprintf('%d de %d pruebas superadas.\n', sum([T.ok]), numel(T));
end

function s = ifelse(c, a, b)
if c, s = a; else, s = b; end
end

function D = experimento_exploracion(K, sig, s, T, ideal)
%EXPERIMENTO_EXPLORACION Experimento seguro en el simulador del kit: política fija
%   u_c = -K x_hat + e_k, e_k ~ N(0, sig^2) (semilla de exploración 100 + s), desde el
%   equilibrio, ruido de par con semilla s, cuantización y filtro base (ideal = false).
%   Devuelve los pares (x_k, u_k, x_{k+1}) con el estado real (X) y el estimado (Xh).
if nargin < 5, ideal = false; end
p = parametros_qube(); d = diseno_base_qube();
rng(100 + s, 'twister');
N = round(T/p.Ts);
e = sig*randn(N + 1, 1);
esc = escenario_qube('C1'); esc.x0 = zeros(4, 1); esc.T = T;
L = simular_qube(ctrl_exploracion(K, e, p.Ts), estimador_base(d), esc, struct('semilla', s, 'ideal', ideal));
n = numel(L.u);
D.X = L.x(1:n-1, :); D.Xn = L.x(2:n, :);
D.Xh = L.xh(1:n-1, :); D.Xhn = L.xh(2:n, :);
D.U = L.u(1:n-1);
D.L = L;
D.max_theta = max(abs(L.x(:, 1)));
D.frac_sat = mean(abs(L.uc) > p.Vmax);
D.viol = sum(abs(L.x(:, 1)) > p.theta_max);
D.max_u = max(abs(L.u));
end

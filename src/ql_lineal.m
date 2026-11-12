function R = ql_lineal(Ad, Bd, W, K0, N, nit, sig, x0, semilla, metodo, Kref)
%QL_LINEAL Q-learning cuadrático (iteración de política, Bradtke et al. 1994) sobre un
%   modelo lineal discreto sin ruido x+ = Ad x + Bd u, usado solo como generador de datos.
%   El algoritmo de aprendizaje no usa Ad ni Bd: solo (x_k, u_k, x_{k+1}, c_k).
%   W  : costo de etapa c_k = [x;u]' W [x;u]
%   K0 : ganancia inicial estabilizante; N muestras por iteración; nit iteraciones
%   sig: desviación estándar de la exploración [V]; x0 estado inicial del experimento
%   Kref (opcional): ganancia de la DARE para registrar el error por iteración.
%   R: K final, historia de K, errores, muestras acumuladas, rango de regresores.
if nargin < 10 || isempty(metodo), metodo = 'ls'; end
if nargin < 11, Kref = []; end
rng(semilla, 'twister');
n = size(Ad, 1); m = size(Bd, 2);
x = x0(:); K = K0;
R.K = K0; R.err = []; R.muestras = 0; R.rango = []; R.cond = [];
if ~isempty(Kref), R.err = norm(K0 - Kref)/norm(Kref); end
tot = 0;
for j = 1:nit
    Z = zeros(N, n + m); Zn = Z; c = zeros(N, 1);
    for k = 1:N
        u = -K*x + sig*randn(m, 1);
        xn = Ad*x + Bd*u;
        z = [x; u];
        Z(k, :) = z'; Zn(k, :) = [xn; -K*xn]'; c(k) = z'*W*z;
        x = xn;
    end
    tot = tot + N;
    [H, info] = ql_evaluar(Z, Zn, c, metodo, false);
    K = ql_politica(H, n);
    R.K(end+1, :) = K; R.muestras(end+1) = tot;
    R.rango(end+1) = info.rango; R.cond(end+1) = info.cond;
    if ~isempty(Kref), R.err(end+1) = norm(K - Kref)/norm(Kref); end
    if any(~isfinite(K)), break; end
end
R.Kfin = K;
end

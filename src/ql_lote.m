function [K, hist] = ql_lote(X, U, Xn, W, K0, nit, metodo, cte)
%QL_LOTE Q-learning por iteración de política sobre un lote fijo de datos (fuera de política).
%   La ecuación de Bellman de Q vale para cualquier u_k registrado (con exploración), por lo
%   que un mismo lote sirve para evaluar cada política K_j:
%     z_k = [x_k; u_k],  zK_{k+1} = [x_{k+1}; -K_j x_{k+1}],  c_k = z_k' W z_k.
%   X, Xn: N x n (estados o estimados en k y k+1); U: N x m (entrada aplicada).
if nargin < 7 || isempty(metodo), metodo = 'ls'; end
if nargin < 8 || isempty(cte), cte = false; end
n = size(X, 2);
Z = [X, U];
c = sum((Z*W).*Z, 2);
K = reshape(K0, 1, []); hist.K = K; hist.rango = []; hist.cond = [];
for j = 1:nit
    Zn = [Xn, -Xn*K'];
    [H, info] = ql_evaluar(Z, Zn, c, metodo, cte);
    Kn = ql_politica(H, n);
    if any(~isfinite(Kn)), break; end
    K = Kn; hist.K(end+1, :) = K; hist.rango(end+1) = info.rango; hist.cond(end+1) = info.cond;
end
end

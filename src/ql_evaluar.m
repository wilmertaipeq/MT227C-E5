function [H, info] = ql_evaluar(Z, Zn, c, metodo, cte)
%QL_EVALUAR Evaluación de política por mínimos cuadrados sobre la ecuación de Bellman de Q.
%   Para la política K evaluada:  z_k' H z_k - zK_{k+1}' H zK_{k+1} = c_k,
%   con z_k = [x_k; u_k] (u_k cualquiera: incluye exploración) y zK_{k+1} = [x_{k+1}; -K x_{k+1}].
%   Z, Zn: N x nz (filas z_k y zK_{k+1}); c: N x 1 costos de etapa.
%   metodo = 'ls' : mínimos cuadrados ordinarios (Bradtke, Ydstie y Barto, 1994)
%            'iv' : variables instrumentales con instrumento phi(z_k) (LSTD-Q)
%   cte = true agrega una columna constante (costo medio por etapa con ruido de proceso).
%   info: rango y condicionamiento de la matriz de regresores (excitación persistente).
if nargin < 4 || isempty(metodo), metodo = 'ls'; end
if nargin < 5 || isempty(cte), cte = false; end
nz = size(Z, 2);
phi = ql_base(Z);
Phi = phi - ql_base(Zn);
Psi = phi;
if cte
    Phi = [Phi, ones(size(Phi, 1), 1)];
    Psi = [Psi, ones(size(Psi, 1), 1)];
end
% Escalado de columnas para un sistema bien condicionado (no cambia la solución exacta)
s = sqrt(sum(Phi.^2, 1)); s(s == 0) = 1;
Phis = Phi./s;
sv = svd(Phis);
info.p = size(Phi, 2);
info.N = size(Phi, 1);
info.rango = sum(sv > max(size(Phis))*eps(max(sv)));
info.cond = max(sv)/min(sv);
info.sv_min = min(sv);
ws = warning('off', 'all');                % avisos de rango/singularidad esperados: se informan en info
switch lower(metodo)
    case 'ls'
        th = (Phis\c)./s';
    case 'iv'
        Psis = Psi./s;
        th = ((Psis'*Phis)\(Psis'*c))./s';
    otherwise
        warning(ws); error('ql_evaluar: método desconocido %s', metodo);
end
warning(ws);
if cte
    info.costo_medio = th(end); th = th(1:end-1);
end
H = ql_theta2H(th, nz);
end

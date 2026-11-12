function [J, Pev, rho] = costo_lazo(Acl, W, X0)
%COSTO_LAZO Costo infinito de un lazo discreto z+ = Acl z con costo de etapa z' W z.
%   J = tr(Pev X0), con Pev = Acl' Pev Acl + W (Lyapunov). X0 = covarianza (o z0 z0') inicial.
%   Si rho(Acl) >= 1 el costo es infinito: J = Inf (se registra como null en results.json).
rho = max(abs(eig(Acl)));
if rho >= 1
    J = Inf; Pev = NaN(size(Acl)); return;
end
Pev = dlyap_propio(Acl, (W + W')/2);
J = trace(Pev*X0);
end

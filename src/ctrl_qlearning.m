function ctrl = ctrl_qlearning(K0, W, o)
%CTRL_QLEARNING Regulador que aprende en línea por Q-learning cuadrático (iteración de
%   política con evaluación por mínimos cuadrados), con la interfaz del simulador del kit:
%     ctrl.ley = @(xhat, t, mem) -> [u_c, mem]
%   No usa (A, B). En cada periodo registra la muestra (z_{k-1}, c_{k-1}, x_k), y cada
%   o.N muestras evalúa la política vigente y la mejora (K <- Huu^-1 Hux).
%   Exploración: u_c = -K s + e_k, con e_k gaussiana de desviación o.sig, mientras se aprende.
%   Con o.retardo = true el estado del aprendizaje es s = [x; v], v = entrada aplicada en
%   el periodo en curso (decidida en el periodo anterior); p = 21 coeficientes.
%
%   Campos de o: N (muestras por iteración), nit (iteraciones), sig [V], semilla, Ts,
%   Vmax, metodo ('ls' o 'iv'), cte (columna constante), retardo, tol (parada), nmax.
%   W: costo de etapa [x;u]' W [x;u] (sin retardo) o [x_{k+1}; u_k]' W [.] (con retardo).
def = struct('N', 60, 'nit', 10, 'sig', 0.5, 'semilla', 7, 'Ts', 2e-3, 'Vmax', 10, ...
             'metodo', 'ls', 'cte', false, 'retardo', false, 'tol', 0, 'nmax', 20000);
f = fieldnames(def);
for i = 1:numel(f), if ~isfield(o, f{i}), o.(f{i}) = def.(f{i}); end, end
rng(o.semilla, 'twister');
mem.e = o.sig*randn(o.nmax, 1);        % secuencia de exploración precalculada (reproducible)
mem.K = reshape(K0, 1, []);
mem.o = o; mem.W = W;
mem.k = 0; mem.j = 0; mem.aprende = true;
ns = 4 + o.retardo;
mem.Z = zeros(o.N, ns + 1); mem.Zn = mem.Z; mem.c = zeros(o.N, 1); mem.b = 0;
mem.s_prev = []; mem.u_prev = 0; mem.v = 0;
mem.hist.K = mem.K; mem.hist.k = 0; mem.hist.rango = []; mem.hist.cond = [];
ctrl.ley = @(xh, t, mem) ley(xh, t, mem);
ctrl.mem = mem;
end

function [uc, mem] = ley(xh, t, mem)
o = mem.o;
x = xh(:);
if o.retardo, s = [x; mem.v]; else, s = x; end
if mem.k > 0 && mem.aprende
    % muestra del periodo anterior: z = [s_prev; u_prev], destino con la política vigente
    z = [mem.s_prev; mem.u_prev];
    zn = [s; -mem.K*s];
    if o.retardo
        cz = [x; mem.u_prev];             % costo del intervalo siguiente (desplazamiento)
    else
        cz = z;
    end
    mem.b = mem.b + 1;
    mem.Z(mem.b, :) = z'; mem.Zn(mem.b, :) = zn'; mem.c(mem.b) = cz'*mem.W*cz;
    if mem.b == o.N                      % evaluación y mejora de la política
        [H, info] = ql_evaluar(mem.Z, mem.Zn, mem.c, o.metodo, o.cte);
        Kn = ql_politica(H, numel(s));
        mem.j = mem.j + 1; mem.b = 0;
        dK = norm(Kn - mem.K)/norm(Kn);
        if all(isfinite(Kn)), mem.K = Kn; end
        mem.hist.K(end+1, :) = mem.K; mem.hist.k(end+1) = mem.k;
        mem.hist.rango(end+1) = info.rango; mem.hist.cond(end+1) = info.cond;
        if mem.j >= o.nit || dK < o.tol, mem.aprende = false; mem.hist.k_fin = mem.k; end
    end
end
e = 0;
if mem.aprende, e = mem.e(min(mem.k + 1, numel(mem.e))); end
uc = -mem.K*s + e;
u_apl = min(max(uc, -o.Vmax), o.Vmax);     % el simulador satura igual
mem.s_prev = s; mem.u_prev = u_apl;
if o.retardo, mem.v = u_apl; end          % se aplicará en el próximo periodo
mem.k = mem.k + 1;
end

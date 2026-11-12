function ctrl = ctrl_retardo(Kz, Vmax)
%CTRL_RETARDO Regulador para el lazo con una muestra de retardo (opción retardo = 1 del kit).
%   Estado aumentado s_k = [x_k; v_k], v_k = entrada que se aplica en [t_k, t_{k+1})
%   (calculada y saturada en el periodo anterior). Ley u_c = -Kz s_k, Kz = [Kx, Kv] (1x5).
%   La memoria guarda v; el simulador aplica sat(u_c) en el periodo siguiente.
if nargin < 2, Vmax = 10; end
Kz = reshape(Kz, 1, []);
ctrl.ley = @(xh, t, mem) ley(xh, mem, Kz, Vmax);
ctrl.mem = struct('v', 0);
end

function [uc, mem] = ley(xh, mem, Kz, Vmax)
uc = -Kz*[xh(:); mem.v];
mem.v = min(max(uc, -Vmax), Vmax);
end

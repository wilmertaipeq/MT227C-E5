function ctrl = ctrl_exploracion(K, e, Ts)
%CTRL_EXPLORACION Ley fija u_c = -K x_hat + e_k con una secuencia de exploración dada e.
%   Sirve para el experimento con política fija (identificación y comparación, E5.5).
K = reshape(K, 1, []);
ctrl.ley = @(xh, t, mem) deal(-K*xh(:) + e(min(round(t/Ts) + 1, numel(e))), mem);
ctrl.mem = [];
end

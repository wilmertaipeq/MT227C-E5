function [K, Ah, Bh, ok] = ident_dare(X, U, Xn, Qd, Rd, Nd)
%IDENT_DARE Equivalencia cierta: identificación por mínimos cuadrados de (A, B) con los
%   mismos datos (x_{k+1} = A x_k + B u_k + e_k) y DARE con el costo (Qd, Nd, Rd).
Th = [X, U]\Xn;                       % [A'; B']
n = size(X, 2);
Ah = Th(1:n, :)'; Bh = Th(n+1:end, :)';
ok = true;
try
    [~, K, info] = dare_sda(Ah, Bh, Qd, Rd, Nd);
    if ~all(isfinite(K)) || info.residuo > 1e-8, ok = false; end
catch
    K = nan(1, n); ok = false;
end
end

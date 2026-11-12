function [Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, Q, R, Ts)
%VAN_LOAN_COSTO Discretización exacta (ZOH) del modelo y del costo cuadrático continuo.
%   Para u constante en [0, Ts]:
%     int_0^Ts (x'Qx + u'Ru) dt = [x0;u]' [Qd Nd; Nd' Rd] [x0;u]
%   Método de Van Loan (1978): con F = [A B; 0 0] y W = blkdiag(Q, R),
%     expm([-F' W; 0 F] Ts) = [E11 E12; 0 E22],  E22 = expm(F Ts),
%     int_0^Ts expm(F' s) W expm(F s) ds = E22' * E12.
n = size(A, 1); m = size(B, 2);
F = [A, B; zeros(m, n + m)];
W = blkdiag(Q, R);
nm = n + m;
C = [-F', W; zeros(nm), F]*Ts;
E = expm(C);
E22 = E(nm+1:end, nm+1:end);
E12 = E(1:nm, nm+1:end);
Wd = E22'*E12;
Wd = (Wd + Wd')/2;                         % simetrizar (error de redondeo)
Ad = E22(1:n, 1:n); Bd = E22(1:n, n+1:end);
Qd = Wd(1:n, 1:n); Nd = Wd(1:n, n+1:end); Rd = Wd(n+1:end, n+1:end);
end

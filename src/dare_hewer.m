function [P, K, hist] = dare_hewer(A, B, Q, R, N, K0, tol, maxit)
%DARE_HEWER Iteración de política basada en modelo (Hewer, 1971) para la DARE con término cruzado.
%   Parte de una ganancia estabilizante K0 (rho(A - B K0) < 1). En cada iteración:
%     evaluación:  P_j = (A - B K_j)' P_j (A - B K_j) + Q - N K_j - K_j' N' + K_j' R K_j
%     mejora:      K_{j+1} = (R + B' P_j B)^-1 (B' P_j A + N')
%   hist: tabla con K_j, ||K_j - K_{j-1}|| y radio espectral por iteración.
if nargin < 7 || isempty(tol), tol = 1e-13; end
if nargin < 8 || isempty(maxit), maxit = 50; end
if isempty(N), N = zeros(size(B)); end
K = K0; hist.K = K0; hist.dK = NaN; hist.rho = max(abs(eig(A - B*K0)));
if hist.rho >= 1, error('dare_hewer: la ganancia inicial no es estabilizante (rho = %.4f).', hist.rho); end
for j = 1:maxit
    Acl = A - B*K;
    Qk = Q - N*K - K'*N' + K'*R*K;
    P = dlyap_propio(Acl, (Qk + Qk')/2);
    Kn = (R + B'*P*B)\(B'*P*A + N');
    d = norm(Kn - K)/norm(Kn);
    K = Kn;
    hist.K(end+1, :) = K; hist.dK(end+1) = d; hist.rho(end+1) = max(abs(eig(A - B*K)));
    if d < tol, break; end
end
Acl = A - B*K; Qk = Q - N*K - K'*N' + K'*R*K;
P = dlyap_propio(Acl, (Qk + Qk')/2);
hist.iter = j;
end

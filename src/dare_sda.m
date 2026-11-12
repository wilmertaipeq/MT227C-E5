function [P, K, info] = dare_sda(A, B, Q, R, N, tol, maxit)
%DARE_SDA Ecuación algebraica de Riccati discreta con término cruzado, por doblamiento (SDA).
%   Minimiza sum x'Qx + 2x'Nu + u'Ru con x+ = Ax + Bu.
%     P = A'PA - (A'PB + N)(R + B'PB)^-1 (B'PA + N') + Q,  K = (R + B'PB)^-1 (B'PA + N')
%   Se elimina el término cruzado (Ab = A - B R^-1 N', Qb = Q - N R^-1 N') y se aplica el
%   algoritmo de doblamiento que preserva la estructura (Chu, Fan, Lin 2005):
%     W = I + G H;  A <- A W^-1 A;  G <- G + A W^-1 G A';  H <- H + A' H W^-1 A
%   H converge cuadráticamente a P. Requiere R > 0.
%   info: iteraciones, residuo relativo, simetría, mín. autovalor de P, radio espectral de A-BK.
if nargin < 5 || isempty(N), N = zeros(size(B)); end
if nargin < 6 || isempty(tol), tol = 1e-15; end
if nargin < 7 || isempty(maxit), maxit = 100; end
n = size(A, 1);
Ri = inv(R);
Ak = A - B*Ri*N'; G = B*Ri*B'; H = Q - N*Ri*N'; H = (H + H')/2;
I = eye(n); it = 0;
for it = 1:maxit
    W = I + G*H;
    AW = Ak/W;                              % Ak * W^-1
    Gn = G + AW*G*Ak';
    Hn = H + Ak'*(H/W)*Ak;                  % H W^-1 = (W'^-1 H')' ; H simétrica
    Ak = AW*Ak;
    dH = norm(Hn - H, 'fro')/max(1, norm(Hn, 'fro'));
    G = (Gn + Gn')/2; H = (Hn + Hn')/2;
    if dH < tol, break; end
end
P = H;
K = (R + B'*P*B)\(B'*P*A + N');
info.iter = it;
info.residuo = residuo_dare(P, A, B, Q, R, N);
info.asimetria = norm(P - P', 'fro')/norm(P, 'fro');
info.min_eig_P = min(eig((P + P')/2));
info.rho_cl = max(abs(eig(A - B*K)));
end

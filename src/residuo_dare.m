function r = residuo_dare(P, A, B, Q, R, N)
%RESIDUO_DARE Residuo relativo normalizado de la DARE con término cruzado:
%   r = ||Res||_F / (||Q||_F + ||A'PA||_F + ||(A'PB+N)(R+B'PB)^-1(B'PA+N')||_F)
if nargin < 6 || isempty(N), N = zeros(size(B)); end
S = A'*P*B + N;
T = S*((R + B'*P*B)\S');
Res = A'*P*A - P - T + Q;
r = norm(Res, 'fro')/(norm(Q, 'fro') + norm(A'*P*A, 'fro') + norm(T, 'fro'));
end

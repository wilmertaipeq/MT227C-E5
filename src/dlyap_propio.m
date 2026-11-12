function X = dlyap_propio(A, Q)
%DLYAP_PROPIO Solución de la ecuación de Lyapunov discreta X = A' X A + Q.
%   Solución directa por producto de Kronecker: (I - kron(A',A')) vec(X) = vec(Q).
%   Adecuada para n <= 10 (este trabajo usa n <= 6). Requiere rho(A) < 1 para que la
%   solución represente un costo finito (no se verifica aquí; ver costo_lazo).
n = size(A, 1);
X = reshape((eye(n^2) - kron(A', A'))\Q(:), n, n);
X = (X + X')/2;
end

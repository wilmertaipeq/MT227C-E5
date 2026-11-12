function phi = ql_base(Z)
%QL_BASE Base cuadrática de la función Q: phi(z) = [z_i z_j]_{i<=j} (filas de Z = muestras).
%   Con nz componentes, p = nz(nz+1)/2 coeficientes (nz = 5 -> 15; nz = 6 -> 21).
%   z' H z = phi(z)' theta  con  theta_ii = H_ii  y  theta_ij = 2 H_ij (i < j).
[N, nz] = size(Z);
p = nz*(nz + 1)/2;
phi = zeros(N, p); c = 0;
for i = 1:nz
    for j = i:nz
        c = c + 1;
        phi(:, c) = Z(:, i).*Z(:, j);
    end
end
end

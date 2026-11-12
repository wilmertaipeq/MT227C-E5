function H = ql_theta2H(theta, nz)
%QL_THETA2H Reconstruye la matriz simétrica H de la función Q a partir de theta (ver ql_base).
H = zeros(nz); c = 0;
for i = 1:nz
    for j = i:nz
        c = c + 1;
        if i == j, H(i, i) = theta(c); else, H(i, j) = theta(c)/2; H(j, i) = theta(c)/2; end
    end
end
end

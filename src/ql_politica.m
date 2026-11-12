function K = ql_politica(H, n)
%QL_POLITICA Mejora de política a partir de H = [Hxx Hxu; Hux Huu]:  K = Huu^-1 Hux  (u = -K x).
K = H(n+1:end, n+1:end)\H(n+1:end, 1:n);
end

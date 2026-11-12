function H = ql_registro(c, L, verificar)
%QL_REGISTRO Reconstruye la historia del aprendizaje de un ctrl_qlearning a partir del
%   registro L de simular_qube: reproduce la ley sobre L.xh (el estimado que usó el
%   controlador) con la misma memoria inicial. Como la ley es determinista, la reproducción
%   es exacta; con verificar = true se comprueba que u_c coincide con L.uc.
if nargin < 3, verificar = true; end
mem = c.mem; N = numel(L.uc); uc = zeros(N, 1);
for k = 1:N
    [uc(k), mem] = c.ley(L.xh(k, :)', L.t(k), mem);
end
if verificar && max(abs(uc - L.uc)) > 1e-9
    error('ql_registro: la reproducción no coincide con el registro (dif %.2e).', max(abs(uc - L.uc)));
end
H = mem.hist;
H.mem = mem;
end

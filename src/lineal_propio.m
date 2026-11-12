function [A, B, A5, B5] = lineal_propio(p)
%LINEAL_PROPIO Linealización analítica propia en el equilibrio superior (alpha = 0).
%   Fórmulas cerradas obtenidas de la deducción simbólica (python/deduccion_modelo.py):
%   con M0 = M(0) y det0 = det(M0),
%     A(3:4,:) = M0^-1 [0, 0, -(Dr + kt km/Rm), 0;  0, mp g Lp/2, 0, -Dp]
%     B(3:4)   = M0^-1 [kt/Rm; 0]
%   Se escribe la inversa 2x2 explícitamente para no compartir código con el kit.
J11 = p.Jm + p.Jh + p.mr*p.r^2/3 + p.mp*p.r^2;
J12 = -p.mp*p.Lp*p.r/2;
J22 = p.mp*p.Lp^2/3;
d0 = J11*J22 - J12^2;
Mi = [J22, -J12; -J12, J11]/d0;
beq = p.Dr + p.kt*p.km/p.Rm;                  % amortiguamiento equivalente del brazo
K = [0, 0, -beq, 0; 0, p.mp*p.g*p.Lp/2, 0, -p.Dp];
A = [0 0 1 0; 0 0 0 1; Mi*K];
B = [0; 0; Mi*[p.kt/p.Rm; 0]];
% 5 estados: x5 = ia
K5 = [0, 0, -p.Dr, 0, p.kt; 0, p.mp*p.g*p.Lp/2, 0, -p.Dp, 0];
A5 = [0 0 1 0 0; 0 0 0 1 0; Mi*K5; 0, 0, -p.km/p.Lm, 0, -p.Rm/p.Lm];
B5 = [0; 0; 0; 0; 1/p.Lm];
end

function dx = modelo_propio(x, u, p, n)
%MODELO_PROPIO Dinámica no lineal propia del grupo (deducida por Euler-Lagrange).
%   dx = modelo_propio(x, u, p)      modelo de 4 estados x = [theta alpha dtheta dalpha]'
%   dx = modelo_propio(x, u, p, 5)   modelo de 5 estados x = [theta alpha dtheta dalpha ia]'
%   Escrito a partir de la deducción de python/deduccion_modelo.py (no llama al kit).
%   Convención: alpha = 0 arriba; sigma = -1 en la geometría para cumplir la regla de signos.
%
%   M(alpha) qdd + h(q, qd) = [kt*ia; 0]
%     M11 = Jm + Jh + mr r^2/3 + mp r^2 + (mp Lp^2/3) sin^2(alpha)
%     M12 = -(mp Lp r/2) cos(alpha),   M22 = mp Lp^2/3
%     h1  = Dr dtheta + (mp Lp^2/3) sin(2 alpha) dtheta dalpha + (mp Lp r/2) sin(alpha) dalpha^2
%     h2  = Dp dalpha - (mp Lp^2/6) sin(2 alpha) dtheta^2 - (mp Lp g/2) sin(alpha)
%   Armadura: Lm dia/dt = u - Rm ia - km dtheta. Con Lm -> 0: ia = (u - km dtheta)/Rm.
if nargin < 4, n = 4; end
al = x(2); w = x(3); ad = x(4);
J11 = p.Jm + p.Jh + p.mr*p.r^2/3 + p.mp*p.r^2 + (p.mp*p.Lp^2/3)*sin(al)^2;
J12 = -(p.mp*p.Lp*p.r/2)*cos(al);
J22 = p.mp*p.Lp^2/3;
h1 = p.Dr*w + (p.mp*p.Lp^2/3)*sin(2*al)*w*ad + (p.mp*p.Lp*p.r/2)*sin(al)*ad^2;
h2 = p.Dp*ad - (p.mp*p.Lp^2/6)*sin(2*al)*w^2 - (p.mp*p.Lp*p.g/2)*sin(al);
if n == 5
    ia = x(5);
else
    ia = (u - p.km*w)/p.Rm;
end
rhs = [p.kt*ia - h1; -h2];
detM = J11*J22 - J12^2;
acc = [J22*rhs(1) - J12*rhs(2); -J12*rhs(1) + J11*rhs(2)]/detM;   % inversa explícita 2x2
dx = [w; ad; acc];
if n == 5
    dx(5) = (u - p.Rm*ia - p.km*w)/p.Lm;
end
end

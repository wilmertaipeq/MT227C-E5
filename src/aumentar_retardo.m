function [Az, Bz, Qz, Nz, Rz, Wd] = aumentar_retardo(Ad, Bd, Qd, Nd, Rd)
%AUMENTAR_RETARDO Modelo aumentado exacto con una muestra de retardo en la entrada.
%   s_k = [x_k; v_k], v_k = u_{k-1} (entrada aplicada en [t_k, t_{k+1})):
%     s_{k+1} = Az s_k + Bz u_k,  Az = [Ad Bd; 0 0],  Bz = [0; 1]
%   Costo continuo exacto: el intervalo k cuesta c_k = s_k' Wd s_k, con Wd = [Qd Nd; Nd' Rd],
%   que no depende de u_k (R = 0). Se desplaza un periodo: J = c_0 + sum_k c(s_{k+1}), con
%   s_{k+1} = Az s_k + Bz u_k, lo que da un problema estándar con R > 0:
%     Qz = Az' Wd Az,  Nz = Az' Wd Bz,  Rz = Bz' Wd Bz = Rd.
%   Costo total desde s_0: J = s_0' (Wd + Pz) s_0, con Pz solución de la DARE (Az,Bz,Qz,Rz,Nz).
n = size(Ad, 1); m = size(Bd, 2);
Az = [Ad, Bd; zeros(m, n + m)];
Bz = [zeros(n, m); eye(m)];
Wd = [Qd, Nd; Nd', Rd];
Qz = Az'*Wd*Az; Qz = (Qz + Qz')/2;
Nz = Az'*Wd*Bz;
Rz = Bz'*Wd*Bz;
end

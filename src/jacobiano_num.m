function [Aj, Bj] = jacobiano_num(f, x0, u0, h)
%JACOBIANO_NUM Jacobianos por diferencias centradas de dx = f(x, u) en (x0, u0).
if nargin < 4, h = 1e-6; end
n = numel(x0); Aj = zeros(n); Bj = zeros(n, 1);
for i = 1:n
    e = zeros(n, 1); e(i) = h;
    Aj(:, i) = (f(x0 + e, u0) - f(x0 - e, u0))/(2*h);
end
Bj(:, 1) = (f(x0, u0 + h) - f(x0, u0 - h))/(2*h);
end

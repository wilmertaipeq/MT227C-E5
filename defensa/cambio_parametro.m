function R = cambio_parametro(varargin)
%CAMBIO_PARAMETRO Herramienta para la defensa: aplica un cambio de parámetro y lo compara con el
%   diseño base del grupo (K de la DARE con costo muestreado exacto, Ts = 2 ms, filtro base del kit).
%   NO forma parte de run_all ni modifica results.json: solo imprime y, si se pide, grafica.
%
%   Uso (desde la carpeta 02_Proyecto o desde defensa/):
%     cambio_parametro('R0', 0.1)                       % control más caro
%     cambio_parametro('Q0', diag([1/(pi/4)^2, 10/(pi/36)^2, 0, 0]))
%     cambio_parametro('Ts', 0.01)                      % periodo de muestreo (rediseña K y el filtro)
%     cambio_parametro('N', 1024)                       % resolución del encoder [cuentas/rev]
%     cambio_parametro('mp', 0.024*1.2)                 % planta real distinta; K sigue siendo el nominal
%     cambio_parametro('mp', 0.024*1.2, 'redisenar', true)   % ... o rediseñado con la planta nueva
%     cambio_parametro('retardo', 1)                    % una muestra de retardo, ganancia sin compensar
%     cambio_parametro('Ts', 0.016, 'retardo', 1, 'escenarios', {'C1'})
%   Se pueden combinar varios cambios en una misma llamada.
%
%   Opciones de diseño : 'Q0', 'R0' (pesos del costo continuo; las métricas del kit siguen usando
%                        los Q0, R0 nominales, así que los J del simulador son comparables).
%   Opciones de lazo   : 'retardo' (0 o 1), 'escenarios' (celda con 'C1','C2','C3','C3b'),
%                        'graficar' (true/false), 'redisenar' (false: el diseño usa la planta
%                        nominal aunque la simulada cambie; true: diseño y filtro con la planta nueva).
%   Cualquier otro nombre es un campo de parametros_qube: Ts, N, mp, Lp, Rm, kt, km, Dr, Dp,
%   Vmax, S_tau, ... Ts y N cambian siempre el diseño y el filtro (son decisiones de implementación).
%
%   Salida R: estructuras base y cambio con K, rho, Ts crítico con retardo, |u_c(0)| y las
%   métricas de metricas_qube por escenario.

raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(raiz); config_rutas();
d = diseno_base_qube();

% ---- opciones ----
op = struct('Q0', d.Q0, 'R0', d.R0, 'retardo', 0, 'redisenar', false, 'graficar', true);
op.escenarios = {'C1', 'C2'};
p0 = parametros_qube();
cambios = {};
for i = 1:2:numel(varargin)
    nm = varargin{i}; v = varargin{i + 1};
    if isfield(op, nm)
        op.(nm) = v;
    elseif isfield(p0, nm)
        cambios(end + 1:end + 2) = {nm, v}; %#ok<AGROW>
    else
        error('cambio_parametro: parámetro desconocido "%s"', nm);
    end
end
pS = parametros_qube(cambios{:});                         % planta simulada
if op.redisenar
    pD = pS;                                              % diseño con la planta nueva
else
    pD = parametros_qube('Ts', pS.Ts, 'N', pS.N);         % diseño con la planta nominal
end

% ---- caso base y caso con el cambio ----
B0 = evaluar(p0, p0, d.Q0, d.R0, 0, op.escenarios, d);
C1 = evaluar(pS, pD, op.Q0, op.R0, op.retardo, op.escenarios, d);
R.base = B0; R.cambio = C1; R.opciones = op; R.cambios_planta = cambios;

% ---- informe en consola ----
fprintf('\n=== cambio_parametro: %s ===\n', describir(cambios, op, d));
if ~op.redisenar && ~isempty(setdiff(cambios(1:2:end), {'Ts', 'N'}))
    fprintf('(la planta simulada cambia, pero K y el filtro se diseñan con la planta nominal)\n');
end
fprintf('%-34s %-30s %-30s\n', '', 'BASE', 'CAMBIO');
fprintf('%-34s %-30s %-30s\n', 'K', vec(B0.K), vec(C1.K));
fprintf('%-34s %-30.5f %-30.5f\n', 'rho(Ad - Bd K) (modelo de diseño)', B0.rho, C1.rho);
fprintf('%-34s %-30s %-30s\n', 'Ts crítico con 1 retardo [ms]', num2str(1e3*B0.Ts_c, '%.2f'), num2str(1e3*C1.Ts_c, '%.2f'));
fprintf('%-34s %-30.2f %-30.2f\n', '|u_c(0)| en C1 / C2 [V] (lineal)', B0.u0(1), C1.u0(1));
fprintf('%-34s %-30.2f %-30.2f\n', '', B0.u0(2), C1.u0(2));
if op.retardo
    fprintf('%-34s %-30s %-30.5f\n', 'rho con 1 retardo sin compensar', '-', C1.rho_ret);
end
fprintf('--- Simulador no lineal del kit (J con Q0, R0 nominales; semilla 1) ---\n');
for i = 1:numel(op.escenarios)
    e = op.escenarios{i}; mb = B0.esc.(e); mc = C1.esc.(e);
    fprintf('%-4s base  : %-5s J = %-9.5f max|u_c| = %6.2f V  sat = %5.1f %%  max|theta| = %.3f rad  ts = %s s\n', ...
        e, mb.estado, mb.J, mb.max_uc, 100*mb.frac_sat, mb.max_theta, num2str(mb.ts));
    fprintf('%-4s cambio: %-5s J = %-9.5f max|u_c| = %6.2f V  sat = %5.1f %%  max|theta| = %.3f rad  ts = %s s\n', ...
        e, mc.estado, mc.J, mc.max_uc, 100*mc.frac_sat, mc.max_theta, num2str(mc.ts));
end
fprintf('Filtro base reconstruido: error relativo de L0 frente al del kit = %.1e\n', B0.errL0);
fprintf('Nota: con cuantización, diferencias de J menores que ~2 %% entre casos son ruido numérico.\n');

if op.graficar
    for i = 1:numel(op.escenarios)
        e = op.escenarios{i}; Lb = B0.log.(e); Lc = C1.log.(e);
        figure('Name', ['cambio_parametro ' e]);
        subplot(3, 1, 1); plot(Lb.t, Lb.x(:, 2), Lc.t, Lc.x(:, 2)); ylabel('\alpha [rad]');
        legend('base', 'cambio'); title(e); grid on;
        subplot(3, 1, 2); plot(Lb.t, Lb.x(:, 1), Lc.t, Lc.x(:, 1)); ylabel('\theta [rad]'); grid on;
        subplot(3, 1, 3); stairs(Lb.t(1:end - 1), Lb.u); hold on; stairs(Lc.t(1:end - 1), Lc.u);
        ylabel('u [V]'); xlabel('t [s]'); grid on;
    end
end
end

% =====================================================================
function S = evaluar(pS, pD, Q, Rr, retardo, escs, d)
% Diseño con la planta pD; simulación con la planta pS.
[A, B] = lineal_qube(pD);
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, Q, Rr, pD.Ts);
[~, K] = dare_sda(Ad, Bd, Qd, Rd, Nd);
S.K = K; S.rho = max(abs(eig(Ad - Bd*K)));
S.rho_ret = max(abs(eig([Ad, Bd; -K, 0])));
S.Ts_c = ts_critico(A, B, Q, Rr);
S.u0 = abs([K*[0; 0.05; 0; 0], K*[0; 0.35; 0; 0]]);
[est, S.errL0] = filtro(pD, d);
ctrl = controlador_lineal(K);
for i = 1:numel(escs)
    esc = escenario_qube(escs{i}, [], pS);
    L = simular_qube(ctrl, est, esc, struct('semilla', 1, 'retardo', retardo));
    S.esc.(esc.nombre) = metricas_qube(L); S.log.(esc.nombre) = L;
end
end

function Tc = ts_critico(A, B, Q, Rr)
% Primer Ts en que la ganancia DARE de ese Ts, aplicada con una muestra de retardo, da rho = 1.
f = @(T) rho_ret(A, B, Q, Rr, T) - 1;
Tg = (1:1:100)*1e-3;
k = find(arrayfun(f, Tg) >= 0, 1);
if isempty(k), Tc = NaN; return; end
if k == 1, Tc = Tg(1); return; end
a = Tg(k - 1); b = Tg(k);
for it = 1:40
    c = (a + b)/2;
    if f(c) >= 0, b = c; else, a = c; end
end
Tc = (a + b)/2;
end

function r = rho_ret(A, B, Q, Rr, T)
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, Q, Rr, T);
[~, K] = dare_sda(Ad, Bd, Qd, Rd, Nd);
r = max(abs(eig([Ad, Bd; -K, 0])));
end

function [est, errL0] = filtro(p, d)
% Filtro de Kalman estacionario como el del kit: ruido de par S_tau por el canal Gw y ruido de
% cuantización q^2/12 en cada encoder. Con la planta nominal reproduce L0 del kit.
[A, B, ~, ~, Gw] = lineal_qube(p);
Ts = p.Ts; n = 4;
[Ad, Bd] = van_loan_costo(A, B, eye(n), 1, Ts);
M = expm([-A, Gw*p.S_tau*Gw'; zeros(n), A']*Ts);
Qw = M(n + 1:end, n + 1:end)'*M(1:n, n + 1:end); Qw = (Qw + Qw')/2;
Rv = (p.q^2/12)*eye(2);
P = dare_sda(Ad', d.C', Qw, Rv, zeros(n, 2));
L0 = P*d.C'/(d.C*P*d.C' + Rv);
errL0 = NaN;
if isequal(p, parametros_qube())
    % Planta, Ts y encoder nominales: se usa el filtro del kit tal cual. Reconstruirlo cambia sus
    % matrices en ~1e-16, y con la cuantización eso basta para alterar J en ~1 % (ver LEEME).
    errL0 = norm(L0 - d.L0)/norm(d.L0);
    est = estimador_base(d);
else
    dd = d; dd.Ad = Ad; dd.Bd = Bd; dd.L0 = L0;
    est = estimador_base(dd);
end
end

function s = vec(v)
s = ['[' strjoin(arrayfun(@(x) sprintf('%.2f', x), v, 'UniformOutput', false), ', ') ']'];
end

function s = describir(cambios, op, d)
s = '';
for i = 1:2:numel(cambios)
    s = [s sprintf('%s = %g; ', cambios{i}, cambios{i + 1})]; %#ok<AGROW>
end
if ~isequal(op.R0, d.R0), s = [s sprintf('R0 = %g; ', op.R0)]; end
if ~isequal(op.Q0, d.Q0), s = [s sprintf('Q0 = diag(%s); ', mat2str(diag(op.Q0)', 4))]; end
if op.retardo, s = [s 'retardo = 1; ']; end
if op.redisenar, s = [s 'rediseñado con la planta nueva; ']; end
if isempty(s), s = 'sin cambios'; end
end

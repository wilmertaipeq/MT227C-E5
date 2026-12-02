function INTERFAZ_QUBE_E5(modo)
%INTERFAZ_QUBE_E5 Simulador interactivo en tiempo real del péndulo de Furuta (QUBE-Servo 2), encargo E5.
%   INTERFAZ_QUBE_E5            abre la interfaz
%   INTERFAZ_QUBE_E5('prueba')  sin ventana: comprueba que el lazo paso a paso de la interfaz
%                               reproduce exactamente kit/simular_qube.m en C1, C2 y C3b
%
%   La interfaz ejecuta el MISMO lazo digital que el simulador oficial del kit (kit/simular_qube.m),
%   pero un periodo de muestreo cada vez, mientras dibuja. En cada periodo Ts:
%     1) mide theta y alpha con encoders cuantizados (2*pi/N);
%     2) estima el estado con el filtro de Kalman base;
%     3) calcula u_c = -K x_hat;
%     4) satura u = sat(u_c, +-10 V) (con retardo: aplica la del periodo anterior);
%     5) integra la planta NO lineal con RK4 (4 subpasos), u constante y ruido de par.
%   Con los valores por defecto da los mismos resultados que simular_qube (ver modo 'prueba').
%
%   Durante la simulación se pueden cambiar: pesos de Q, R, controlador, masa del péndulo,
%   retardo, ruido y velocidad, y aplicar golpes (impulsos de par). Ts y la resolución del
%   encoder reinician la simulación porque cambian el filtro y el diseño.
%
%   Requiere el kit del curso (kit/) y las funciones del grupo (src/): se agregan con config_rutas.
%   MATLAB R2021a o posterior, sin toolboxes.
%   Escrito con asistencia de IA (Claude), 01/12/2026; ver informe/anexo_IA_E5.tex.

if nargin < 1, modo = ''; end
config_rutas();
if strcmpi(modo, 'prueba')
    prueba_equivalencia();
    return
end
crear_interfaz();
end

%% =====================================================================================
%  Interfaz
%  =====================================================================================
function crear_interfaz()
fig = figure('Name', 'QUBE-Servo 2 - Simulador interactivo en tiempo real (MT227C, encargo E5)', ...
    'NumberTitle', 'off', 'Color', [0.96 0.96 0.97], 'Units', 'pixels', ...
    'Position', posicion_inicial(), 'MenuBar', 'none', 'ToolBar', 'figure', ...
    'CloseRequestFcn', @cerrar);
bg = [0.96 0.96 0.97]; azul = [0.10 0.30 0.70];
H = struct();
fM = fuente_mono();

% ---------------- Columna izquierda: configuración ----------------
pc = uipanel(fig, 'Title', 'Configuración', 'FontWeight', 'bold', 'Units', 'normalized', ...
    'Position', [0.005 0.135 0.205 0.86], 'BackgroundColor', bg);
y = 0.955; dy = 0.052;
H.escenario = fila_popup(pc, y, 'Escenario', {'C1: alfa0 = 0.05 rad', 'C2: alfa0 = 0.35 rad (satura)', ...
    'C3: impulso pequeño en t = 1 s', 'C3b: impulso grande en t = 1 s', 'Libre: continuo, con golpes manuales'}, 1);
y = y - dy;
H.control = fila_popup(pc, y, 'Controlador', {'K DARE del grupo (costo exacto)', 'K0 base del kit (emulada)', ...
    'K DARE rediseñada para 1 retardo', 'Sin control (lazo abierto)'}, 1);
y = y - 1.25*dy;
[H.qth, H.qth_txt] = fila_slider(pc, y, 'Peso de theta en Q', -1, 2, 0); y = y - dy;
[H.qal, H.qal_txt] = fila_slider(pc, y, 'Peso de alfa en Q', -1, 2, 0); y = y - dy;
[H.rr, H.rr_txt]   = fila_slider(pc, y, 'Peso de R', -1, 2, 0); y = y - dy;
[H.mp, H.mp_txt]   = fila_slider(pc, y, 'Masa del péndulo', -30, 30, 0); y = y - 1.25*dy;
H.Ts = fila_popup(pc, y, 'Periodo Ts (reinicia)', {'1 ms', '2 ms', '5 ms', '10 ms', '14 ms', '16 ms', '20 ms'}, 2); y = y - dy;
H.N = fila_popup(pc, y, 'Encoder [cuentas] (reinicia)', {'512', '1024', '2048', '4096'}, 3); y = y - dy;
H.vel = fila_popup(pc, y, 'Velocidad de reproducción', {'0.1x (cámara lenta)', '0.25x', '0.5x', '1x (tiempo real)', '2x', '4x'}, 4);
y = y - 1.2*dy;
H.retardo = uicontrol(pc, 'Style', 'checkbox', 'String', 'Retardo de 1 muestra en la acción', 'Units', 'normalized', ...
    'Position', [0.05 y 0.9 0.04], 'BackgroundColor', bg, 'Value', 0); y = y - 0.045;
H.ruido = uicontrol(pc, 'Style', 'checkbox', 'String', 'Ruido de par en la planta', 'Units', 'normalized', ...
    'Position', [0.05 y 0.9 0.04], 'BackgroundColor', bg, 'Value', 1); y = y - 0.045;
H.xh = uicontrol(pc, 'Style', 'checkbox', 'String', 'Mostrar el estado estimado x_hat', 'Units', 'normalized', ...
    'Position', [0.05 y 0.9 0.04], 'BackgroundColor', bg, 'Value', 1); y = y - 0.06;
uicontrol(pc, 'Style', 'text', 'Units', 'normalized', 'Position', [0.04 0.01 0.92 y - 0.01], 'BackgroundColor', bg, ...
    'HorizontalAlignment', 'left', 'FontSize', 8, 'ForegroundColor', [0.3 0.3 0.3], 'String', { ...
    'Pesos: multiplican a Q0 y R0', '(escala logarítmica, 0.1 a 100).', ...
    'Masa: cambia la planta real; el', 'controlador sigue con la nominal.', ...
    'Todo se cambia en vivo, salvo Ts', 'y el encoder, que reinician.'});

% ---------------- Botones ----------------
H.btn_run = uicontrol(fig, 'Style', 'pushbutton', 'String', 'INICIAR', 'FontWeight', 'bold', 'FontSize', 11, ...
    'Units', 'normalized', 'Position', [0.005 0.07 0.1 0.055], 'BackgroundColor', [0.20 0.62 0.30], ...
    'ForegroundColor', 'w', 'Callback', @(s, e) cb_iniciar(fig));
uicontrol(fig, 'Style', 'pushbutton', 'String', 'REINICIAR', 'FontWeight', 'bold', 'Units', 'normalized', ...
    'Position', [0.11 0.07 0.1 0.055], 'Callback', @(s, e) cb_reiniciar(fig));
uicontrol(fig, 'Style', 'pushbutton', 'String', 'Golpe al brazo', 'Units', 'normalized', ...
    'Position', [0.005 0.01 0.1 0.055], 'Callback', @(s, e) cb_golpe(fig, 1), ...
    'TooltipString', 'Impulso de par de 2e-3 N m s sobre el brazo (como C3b)');
uicontrol(fig, 'Style', 'pushbutton', 'String', 'Exportar datos', 'Units', 'normalized', ...
    'Position', [0.11 0.01 0.1 0.055], 'Callback', @(s, e) cb_exportar(fig), ...
    'TooltipString', 'Guarda la simulación en el workspace (variable sim_qube) y en un CSV');

% ---------------- Centro: animación 3D y programa en vivo ----------------
H.ax3 = axes('Parent', fig, 'Units', 'normalized', 'Position', [0.245 0.43 0.33 0.53]);
pp = uipanel(fig, 'Title', 'Programa en vivo: lazo digital en el paso actual', 'FontWeight', 'bold', ...
    'Units', 'normalized', 'Position', [0.215 0.01 0.355 0.37], 'BackgroundColor', bg);
H.prog = uicontrol(pp, 'Style', 'listbox', 'Units', 'normalized', 'Position', [0.01 0.01 0.98 0.92], ...
    'FontName', fM, 'FontSize', 9, 'String', {''}, 'Max', 2, 'Value', []);

% ---------------- Derecha: gráficas y paneles ----------------
H.axth = axes('Parent', fig, 'Units', 'normalized', 'Position', [0.645 0.80 0.345 0.165]);
H.axal = axes('Parent', fig, 'Units', 'normalized', 'Position', [0.645 0.595 0.345 0.165]);
H.axu  = axes('Parent', fig, 'Units', 'normalized', 'Position', [0.645 0.39 0.345 0.165]);
pd = uipanel(fig, 'Title', 'Diseño del controlador', 'FontWeight', 'bold', ...
    'Units', 'normalized', 'Position', [0.575 0.01 0.215 0.33], 'BackgroundColor', bg);
H.dis = uicontrol(pd, 'Style', 'listbox', 'Units', 'normalized', 'Position', [0.01 0.01 0.98 0.92], ...
    'FontName', fM, 'FontSize', 8.5, 'String', {''}, 'Max', 2, 'Value', []);
pm = uipanel(fig, 'Title', 'Métricas en vivo', 'FontWeight', 'bold', 'Units', 'normalized', ...
    'Position', [0.795 0.01 0.2 0.33], 'BackgroundColor', bg);
H.met = uicontrol(pm, 'Style', 'listbox', 'Units', 'normalized', 'Position', [0.01 0.01 0.98 0.92], ...
    'FontName', fM, 'FontSize', 8.5, 'String', {''}, 'Max', 2, 'Value', []);
H.estado = uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'Position', [0.245 0.385 0.33 0.035], ...
    'FontSize', 11, 'FontWeight', 'bold', 'BackgroundColor', bg, 'ForegroundColor', azul, 'String', 'Listo');

% Callbacks de los controles: solo marcan que hay cambios; el lazo los aplica
for c = {'escenario', 'Ts', 'N'}
    set(H.(c{1}), 'Callback', @(s, e) cb_reiniciar(fig));
end
for c = {'control', 'qth', 'qal', 'rr', 'mp', 'retardo', 'ruido', 'vel', 'xh'}
    set(H.(c{1}), 'Callback', @(s, e) cb_parametro(fig));
end

setappdata(fig, 'H', H);
setappdata(fig, 'corriendo', false);
setappdata(fig, 'pendiente', struct('reiniciar', false, 'golpe', 0));
reiniciar(fig);
end

%% ---------------- Callbacks ----------------
function cb_iniciar(fig)
if getappdata(fig, 'corriendo')
    setappdata(fig, 'corriendo', false);           % pausa: el lazo termina en el siguiente cuadro
    return
end
S = getappdata(fig, 'S');
if S.sim.terminado, reiniciar(fig); end
correr(fig);
end

function cb_reiniciar(fig)
if getappdata(fig, 'corriendo')
    pd = getappdata(fig, 'pendiente'); pd.reiniciar = true; setappdata(fig, 'pendiente', pd);
else
    reiniciar(fig);
end
end

function cb_golpe(fig, signo)
if getappdata(fig, 'corriendo')
    pd = getappdata(fig, 'pendiente'); pd.golpe = signo; setappdata(fig, 'pendiente', pd);
else
    S = getappdata(fig, 'S');
    S.sim = golpe(S.sim, S.pS, signo*2e-3);
    setappdata(fig, 'S', S); dibujar(fig, S);
end
end

function cb_parametro(fig)
H = getappdata(fig, 'H'); actualizar_etiquetas(H);
if ~getappdata(fig, 'corriendo')                  % en pausa: aplicar y mostrar ya
    S = getappdata(fig, 'S');
    S = aplicar_cambios(H, S);
    setappdata(fig, 'S', S); dibujar(fig, S);
end
end

function cb_exportar(fig)
S = getappdata(fig, 'S');
r = registro(S.sim, S.esc);
assignin('base', 'sim_qube', r);
arch = fullfile(pwd, sprintf('sim_qube_%s.csv', datestr(now, 'yyyymmdd_HHMMSS')));
n = numel(r.u);
M = [r.t(1:n), r.x(1:n, :), r.xh, r.uc, r.u];
fid = fopen(arch, 'w');
fprintf(fid, 't,theta,alpha,dtheta,dalpha,theta_hat,alpha_hat,dtheta_hat,dalpha_hat,u_c,u\n');
fprintf(fid, [repmat('%.6g,', 1, 10) '%.6g\n'], M');
fclose(fid);
H = getappdata(fig, 'H');
set(H.estado, 'String', sprintf('Exportado: variable sim_qube y %s', arch));
end

function cerrar(fig, ~)
setappdata(fig, 'corriendo', false);
delete(fig);
end

%% ---------------- Reinicio y lazo principal ----------------
function reiniciar(fig)
H = getappdata(fig, 'H');
actualizar_etiquetas(H);
S = struct();
S.Ts = valor_Ts(H); S.N = valor_N(H);
S.d = diseno_base_qube();
pN = parametros_qube('Ts', S.Ts, 'N', S.N);       % planta nominal (diseño)
S.pN = pN;
S.est = filtro_base(pN, S.d);
S.esc = escenario_interfaz(get(H.escenario, 'Value'), pN);
S.cfg = struct('control', NaN, 'qth', NaN, 'qal', NaN, 'rr', NaN, 'mp', NaN);
S.pS = pN;
S = aplicar_cambios(H, S);
S.sim = iniciar_sim(S.esc, S.pS, S.Ts, S.est);
setappdata(fig, 'S', S);
preparar_graficos(fig, S);
dibujar(fig, S);
set(H.estado, 'String', sprintf('Listo: %s. Pulsa INICIAR.', S.esc.descripcion));
set(H.btn_run, 'String', 'INICIAR', 'BackgroundColor', [0.20 0.62 0.30]);
end

function correr(fig)
H = getappdata(fig, 'H');
setappdata(fig, 'corriendo', true);
set(H.btn_run, 'String', 'PAUSA', 'BackgroundColor', [0.85 0.45 0.10]);
reloj = tic; acum = 0; ultimo = 0;
while ishghandle(fig) && getappdata(fig, 'corriendo')
    S = getappdata(fig, 'S');
    pd = getappdata(fig, 'pendiente');
    if pd.reiniciar
        pd.reiniciar = false; setappdata(fig, 'pendiente', pd);
        reiniciar(fig); setappdata(fig, 'corriendo', true);
        set(H.btn_run, 'String', 'PAUSA', 'BackgroundColor', [0.85 0.45 0.10]);
        reloj = tic; acum = 0; ultimo = 0;
        continue
    end
    S = aplicar_cambios(H, S);
    if pd.golpe ~= 0
        S.sim = golpe(S.sim, S.pS, pd.golpe*2e-3);
        pd.golpe = 0; setappdata(fig, 'pendiente', pd);
    end
    ahora = toc(reloj); acum = acum + (ahora - ultimo)*S.vel/S.Ts; ultimo = ahora;
    npasos = min(floor(acum), max(1, round(0.08*S.vel/S.Ts)));   % a lo sumo ~80 ms de simulación por cuadro
    acum = acum - npasos; if acum > 5, acum = 0; end
    for i = 1:npasos
        S.sim = paso(S.sim, S);
        if S.sim.terminado, break; end
    end
    setappdata(fig, 'S', S);
    dibujar(fig, S);
    drawnow;
    if ~ishghandle(fig), return; end
    if S.sim.terminado
        setappdata(fig, 'corriendo', false);
    end
end
if ishghandle(fig)
    S = getappdata(fig, 'S');
    if S.sim.terminado
        set(H.btn_run, 'String', 'REPETIR', 'BackgroundColor', [0.20 0.62 0.30]);
    else
        set(H.btn_run, 'String', 'CONTINUAR', 'BackgroundColor', [0.20 0.62 0.30]);
        set(H.estado, 'String', sprintf('En pausa en t = %.3f s', S.sim.k*S.Ts));
    end
end
end

%% =====================================================================================
%  Núcleo numérico (mismo lazo que kit/simular_qube.m)
%  =====================================================================================
function sim = iniciar_sim(esc, pS, Ts, est)
Tmax = esc.T; if isinf(Tmax), Tmax = 600; end
Nk = round(Tmax/Ts);
sim.Nk = Nk; sim.k = 0; sim.terminado = false; sim.motivo = '';
sim.x = esc.x0(:); sim.xh = zeros(4, 1); sim.u_ant = 0; sim.u_cola = 0; sim.memc = struct('v', 0);
sim.X = nan(Nk + 1, 4); sim.X(1, :) = sim.x';
sim.XH = nan(Nk, 4); sim.UC = nan(Nk, 1); sim.U = nan(Nk, 1); sim.Y = nan(Nk, 2);
sim.kimp = -1; if esc.I_imp ~= 0, sim.kimp = round(esc.t_imp/Ts); end
sim.est = est; sim.golpes = [];
rng(1, 'twister');                                % misma semilla que los escenarios del informe
end

function sim = paso(sim, S)
% Un periodo de muestreo del lazo digital, idéntico a kit/simular_qube.m.
k = sim.k; p = S.pS; Ts = S.Ts; nsub = 4; h = Ts/nsub;
if k >= sim.Nk, sim.terminado = true; sim.motivo = 'fin'; return; end
x = sim.x;
if k == sim.kimp                                  % impulso del escenario (C3, C3b)
    x(3:4) = x(3:4) + masa_qube(x(2), p) \ [S.esc.I_imp; 0];
    sim.X(k + 1, :) = x';
end
y = S.pN.q*round(x(1:2)/S.pN.q);                  % 1) medir: encoders cuantizados
if k == 0                                         % 2) estimar
    [xh, ~] = sim.est.inicio(y);
else
    [xh, ~] = sim.est.actualizar(sim.xh, y, sim.u_ant, []);
end
if S.tipo == 3                                    % 3) controlar
    uc = -S.Kz*[xh; sim.memc.v];
    sim.memc.v = min(max(uc, -p.Vmax), p.Vmax);
else
    uc = -S.K*xh;
end
u_calc = min(max(uc, -p.Vmax), p.Vmax);           % 4) saturar
if S.retardo
    u = sim.u_cola; sim.u_cola = u_calc;
else
    u = u_calc;
end
for j = 1:nsub                                    % 5) planta no lineal, RK4, u constante
    td = 0;
    if S.ruido, td = sqrt(p.S_tau/h)*randn(); end
    k1 = modelo_qube(x, u, p, td);
    k2 = modelo_qube(x + h/2*k1, u, p, td);
    k3 = modelo_qube(x + h/2*k2, u, p, td);
    k4 = modelo_qube(x + h*k3, u, p, td);
    x = x + h/6*(k1 + 2*k2 + 2*k3 + k4);
end
sim.u_ant = u; sim.x = x; sim.xh = xh; sim.k = k + 1;
sim.X(k + 2, :) = x'; sim.XH(k + 1, :) = xh'; sim.UC(k + 1) = uc; sim.U(k + 1) = u; sim.Y(k + 1, :) = y';
if abs(x(2)) > pi/2
    sim.terminado = true; sim.motivo = 'cayo';
elseif sim.k >= sim.Nk
    sim.terminado = true; sim.motivo = 'fin';
end
end

function sim = golpe(sim, p, I)
x = sim.x;
x(3:4) = x(3:4) + masa_qube(x(2), p) \ [I; 0];
sim.x = x; sim.X(sim.k + 1, :) = x';
sim.golpes(end + 1) = sim.k;
end

function S = aplicar_cambios(H, S)
% Lee los controles y rediseña solo si cambió algo que afecta al diseño o a la planta.
S.vel = valor_vel(H);
S.retardo = get(H.retardo, 'Value') == 1;
S.ruido = get(H.ruido, 'Value') == 1;
c = struct('control', get(H.control, 'Value'), 'qth', 10^get(H.qth, 'Value'), ...
    'qal', 10^get(H.qal, 'Value'), 'rr', 10^get(H.rr, 'Value'), 'mp', round(get(H.mp, 'Value')));
nuevo = ~isequal(c, S.cfg);
if nuevo || ~isfield(S, 'retardo_dis') || S.retardo_dis ~= S.retardo
    S.cfg = c;
    S.pS = parametros_qube('Ts', S.Ts, 'N', S.N, 'mp', S.pN.mp*(1 + c.mp/100));
    S = disenar(S);
    S.retardo_dis = S.retardo;
    S.lineas_dis = texto_diseno(S);
end
end

function S = disenar(S)
persistent cache
if isempty(cache), cache = containers.Map(); end
d = S.d; c = S.cfg; pN = S.pN; Ts = S.Ts;
Q = diag([c.qth/(pi/4)^2, c.qal/(pi/36)^2, 0, 0]); R = c.rr*d.R0;
[A, B] = lineal_qube(pN);
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, Q, R, Ts);
S.Ad = Ad; S.Bd = Bd; S.Q = Q; S.R = R; S.tipo = c.control; S.Kz = zeros(1, 5);
switch c.control
    case 1
        [~, K] = dare_sda(Ad, Bd, Qd, Rd, Nd); S.nombre = 'K DARE (Van Loan + DARE)';
    case 2
        K = lqr_continuo(A, B, Q, R); S.nombre = 'K0 (LQR continuo, emulado)';
    case 3
        [Az, Bz, Qz, Nz, Rz] = aumentar_retardo(Ad, Bd, Qd, Nd, Rd);
        [~, Kz] = dare_sda(Az, Bz, Qz, Rz, Nz);
        S.Kz = Kz; K = Kz(1:4); S.nombre = 'Kz DARE aumentada (1 retardo)';
    otherwise
        K = zeros(1, 4); S.nombre = 'Sin control (u = 0)';
end
S.K = reshape(K, 1, 4);
% Lazo cerrado con la planta nominal (lo que "cree" el diseño)
if S.tipo == 3
    [Az, Bz] = aumentar_retardo(Ad, Bd, Qd, Nd, Rd);
    if S.retardo
        Acl = Az - Bz*S.Kz;
    else
        % sin retardo en la planta: u_k = -Kx x_k - Kv v_k se aplica ya y v_{k+1} = u_k
        Acl = [Ad - Bd*S.Kz(1:4), -Bd*S.Kz(5); -S.Kz(1:4), -S.Kz(5)];
    end
elseif S.retardo
    Acl = [Ad, Bd; -S.K, 0];
else
    Acl = Ad - Bd*S.K;
end
S.polos = eig(Acl);
S.rho = max(abs(S.polos));
% Ts crítico con 1 retardo para la ganancia DARE con estos pesos (caché por pesos)
clave = sprintf('%.6g_%.6g_%.6g', c.qth, c.qal, c.rr);
if isKey(cache, clave)
    S.Ts_c = cache(clave);
else
    S.Ts_c = ts_critico(A, B, Q, R); cache(clave) = S.Ts_c;
end
end

function K = lqr_continuo(A, B, Q, R)
% LQR continuo por la Riccati continua (sin toolboxes): método de la matriz hamiltoniana.
n = size(A, 1);
Hm = [A, -B/R*B'; -Q, -A'];
[V, D] = eig(Hm);
[~, i] = sort(real(diag(D)));
V = V(:, i(1:n));
P = real(V(n + 1:end, :)/V(1:n, :)); P = (P + P')/2;
K = R\(B'*P);
end

function Tc = ts_critico(A, B, Q, R)
f = @(T) rho_ret(A, B, Q, R, T) - 1;
Tg = (1:1:60)*1e-3;
v = arrayfun(f, Tg);
k = find(v >= 0, 1);
if isempty(k), Tc = NaN; return; end
if k == 1, Tc = Tg(1); return; end
a = Tg(k - 1); b = Tg(k);
for it = 1:30
    m = (a + b)/2;
    if f(m) >= 0, b = m; else, a = m; end
end
Tc = (a + b)/2;
end

function r = rho_ret(A, B, Q, R, T)
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, Q, R, T);
[~, K] = dare_sda(Ad, Bd, Qd, Rd, Nd);
r = max(abs(eig([Ad, Bd; -K, 0])));
end

function est = filtro_base(p, d)
% Filtro base del kit; si Ts o N cambian, se recalcula igual que el kit (ruido de par y de cuantización).
if p.Ts == 2e-3 && p.N == 2048
    est = estimador_base(d);
    return
end
[A, B, ~, ~, Gw] = lineal_qube(p);
n = 4; Ts = p.Ts;
[Ad, Bd] = van_loan_costo(A, B, eye(n), 1, Ts);
M = expm([-A, Gw*p.S_tau*Gw'; zeros(n), A']*Ts);
Qw = M(n + 1:end, n + 1:end)'*M(1:n, n + 1:end); Qw = (Qw + Qw')/2;
Rv = (p.q^2/12)*eye(2);
P = dare_sda(Ad', d.C', Qw, Rv, zeros(n, 2));
dd = d; dd.Ad = Ad; dd.Bd = Bd; dd.L0 = P*d.C'/(d.C*P*d.C' + Rv);
est = estimador_base(dd);
end

function esc = escenario_interfaz(i, p)
nombres = {'C1', 'C2', 'C3', 'C3b'};
if i <= 4
    esc = escenario_qube(nombres{i}, [], p);
    desc = {'C1 (alfa0 = 0.05 rad)', 'C2 (alfa0 = 0.35 rad)', 'C3 (impulso 6e-4 N m s en t = 1 s)', ...
            'C3b (impulso 2e-3 N m s en t = 1 s)'};
    esc.descripcion = desc{i};
else
    esc = escenario_qube('C1', [], p);
    esc.nombre = 'Libre'; esc.x0 = [0; 0.05; 0; 0]; esc.T = Inf;
    esc.descripcion = 'modo libre (hasta 600 s; usa Golpe al brazo)';
end
end

function r = registro(sim, esc)
n = sim.k;
r.t = (0:n)'*esc.p.Ts; r.x = sim.X(1:n + 1, :); r.xh = sim.XH(1:n, :);
r.uc = sim.UC(1:n); r.u = sim.U(1:n); r.impulso = []; r.esc = esc; r.esc.T = n*esc.p.Ts;
r.opts = struct('ideal', false, 'semilla', 1, 'retardo', 0, 'nsub', 4, 'ruido', true);
end

%% =====================================================================================
%  Dibujo
%  =====================================================================================
function preparar_graficos(fig, S)
H = getappdata(fig, 'H');
cla(H.ax3);
[G.hB, G.hP, G.hM] = escena_qube(H.ax3, S.pS, [0.35 0.35 0.35], [0.85 0.10 0.10]);
title(H.ax3, '');
G.tit = title(H.ax3, 't = 0.000 s', 'FontSize', 12);
Tv = S.esc.T; if isinf(Tv), Tv = 6; end
ejes = {H.axth, H.axal, H.axu};
etq = {'\theta brazo [rad]', '\alpha péndulo [rad]', 'u [V]'};
for i = 1:3
    cla(ejes{i}); hold(ejes{i}, 'on'); grid(ejes{i}, 'on'); box(ejes{i}, 'on');
    ylabel(ejes{i}, etq{i}); xlim(ejes{i}, [0 Tv]);
end
G.th = plot(H.axth, nan, nan, 'b', 'LineWidth', 1.2);
G.thh = plot(H.axth, nan, nan, 'k:', 'LineWidth', 1);
plot(H.axth, [0 1e4], [1 1]*pi/2, 'r--'); plot(H.axth, [0 1e4], -[1 1]*pi/2, 'r--');
ylim(H.axth, [-0.6 0.6]);
G.al = plot(H.axal, nan, nan, 'r', 'LineWidth', 1.2);
G.alh = plot(H.axal, nan, nan, 'k:', 'LineWidth', 1);
plot(H.axal, [0 1e4], [0.02 0.02], 'Color', [0.2 0.6 0.2]); plot(H.axal, [0 1e4], -[0.02 0.02], 'Color', [0.2 0.6 0.2]);
ylim(H.axal, [-0.1 0.1]);
G.uc = plot(H.axu, nan, nan, 'Color', [0.65 0.65 0.95]);
G.u = plot(H.axu, nan, nan, 'b', 'LineWidth', 1.2);
plot(H.axu, [0 1e4], [10 10], 'r--'); plot(H.axu, [0 1e4], [-10 -10], 'r--');
ylim(H.axu, [-12 12]); xlabel(H.axu, 't [s]');
legend(H.axu, [G.uc, G.u], {'u_c calculada', 'u aplicada'}, 'Location', 'northeast');
legend(H.axal, [G.al, G.alh], {'real', 'estimado'}, 'Location', 'northeast');
setappdata(fig, 'G', G);
end

function dibujar(fig, S)
H = getappdata(fig, 'H'); G = getappdata(fig, 'G');
sim = S.sim; k = sim.k; Ts = S.Ts; t = k*Ts;
x = sim.X(k + 1, :);
dibujar_qube(G.hB, G.hP, G.hM, x(1), x(2), S.pS);
set(G.tit, 'String', sprintf('t = %.3f s   theta = %+.3f rad   alfa = %+.4f rad', t, x(1), x(2)));
% Ventana de las gráficas
Tv = S.esc.T;
if isinf(Tv)
    t0 = max(0, t - 6); t1 = max(6, t);
else
    t0 = 0; t1 = Tv;
end
i0 = max(1, floor(t0/Ts) + 1); i1 = k + 1;
paso_d = max(1, floor((i1 - i0)/1500));           % a lo sumo ~1500 puntos por curva
ix = i0:paso_d:i1; iu = ix(ix <= k);
tt = (ix - 1)*Ts; tu = (iu - 1)*Ts;
vh = get(H.xh, 'Value') == 1;
set(G.th, 'XData', tt, 'YData', sim.X(ix, 1));
set(G.al, 'XData', tt, 'YData', sim.X(ix, 2));
if vh && ~isempty(iu)
    set(G.thh, 'XData', tu, 'YData', sim.XH(iu, 1)); set(G.alh, 'XData', tu, 'YData', sim.XH(iu, 2));
else
    set(G.thh, 'XData', nan, 'YData', nan); set(G.alh, 'XData', nan, 'YData', nan);
end
if ~isempty(iu)
    set(G.uc, 'XData', tu, 'YData', sim.UC(iu)); set(G.u, 'XData', tu, 'YData', sim.U(iu));
end
for a = [H.axth, H.axal, H.axu], xlim(a, [t0 t1]); end
yl = max(0.1, 1.15*max(abs(sim.X(ix, 2)))); ylim(H.axal, [-yl yl]);
yt = max(0.6, 1.15*max(abs(sim.X(ix, 1)))); ylim(H.axth, [-yt yt]);
set(H.prog, 'String', texto_programa(S));
set(H.dis, 'String', S.lineas_dis);
set(H.met, 'String', texto_metricas(S));
% Estado
if sim.terminado
    if strcmp(sim.motivo, 'cayo')
        set(H.estado, 'String', sprintf('El péndulo CAYÓ en t = %.3f s (|alfa| > pi/2)', t), 'ForegroundColor', [0.8 0.1 0.1]);
    else
        set(H.estado, 'String', sprintf('Fin de %s en t = %.2f s', S.esc.nombre, t), 'ForegroundColor', [0.1 0.3 0.7]);
    end
elseif getappdata(fig, 'corriendo')
    set(H.estado, 'String', sprintf('Simulando %s a %gx   (k = %d, Ts = %g ms)', S.esc.nombre, S.vel, k, 1e3*Ts), ...
        'ForegroundColor', [0.1 0.5 0.2]);
end
end

function L = texto_programa(S)
sim = S.sim; k = sim.k; f = @(v) sprintf('%+9.4f', v);
if k == 0
    L = {'Aún no se ha ejecutado ningún periodo. Pulsa INICIAR.', '', ...
         'En cada periodo Ts el programa hace (kit/simular_qube.m):', ...
         '  1) MEDIR      y = q*round(x(1:2)/q)          encoders de N cuentas', ...
         '  2) ESTIMAR    x_hat = Ad x_hat + Bd u + L0 (y - C(Ad x_hat + Bd u))', ...
         '  3) CONTROLAR  u_c = -K x_hat', ...
         '  4) SATURAR    u = sat(u_c, +-10 V)           (con retardo: la del periodo anterior)', ...
         '  5) PLANTA     x(k+1) = RK4 no lineal, 4 subpasos, u constante, ruido de par'};
    return
end
i = k;                                            % último periodo ejecutado (índice 1..k)
x = sim.X(i, :); xn = sim.X(i + 1, :); xh = sim.XH(i, :); y = sim.Y(i, :); uc = sim.UC(i); u = sim.U(i);
if S.tipo == 3, Ks = sprintf('Kz = [%s]', strjoin(arrayfun(@(v) sprintf('%.2f', v), S.Kz, 'UniformOutput', false), ' '));
else, Ks = sprintf('K = [%s]', strjoin(arrayfun(@(v) sprintf('%.2f', v), S.K, 'UniformOutput', false), ' ')); end
if S.retardo, nota = '(retardo: u de k-1)'; else, nota = ''; end
L = {sprintf('PERIODO k = %d    t = %.3f s    Ts = %g ms    N = %d cuentas', i - 1, (i - 1)*S.Ts, 1e3*S.Ts, S.N), ...
     sprintf('  estado real x       = [%s %s %s %s]', f(x(1)), f(x(2)), f(x(3)), f(x(4))), ...
     '1) MEDIR (encoders cuantizados, paso q = 2*pi/N)', ...
     sprintf('     y = [theta alfa]  = [%s %s] rad', f(y(1)), f(y(2))), ...
     '2) ESTIMAR (filtro de Kalman base del kit)', ...
     sprintf('     x_hat             = [%s %s %s %s]', f(xh(1)), f(xh(2)), f(xh(3)), f(xh(4))), ...
     sprintf('     error x - x_hat   = [%s %s %s %s]', f(x(1) - xh(1)), f(x(2) - xh(2)), f(x(3) - xh(3)), f(x(4) - xh(4))), ...
     sprintf('3) CONTROLAR  u_c = -K x_hat  con  %s', Ks), ...
     sprintf('     u_c               = %s V', f(uc)), ...
     sprintf('4) SATURAR    u = sat(u_c, +-10 V) = %s V  %s', f(u), nota), ...
     sprintf('5) PLANTA no lineal (RK4, mp = %.4f kg, ruido %s)', S.pS.mp, si_no(S.ruido)), ...
     sprintf('     x(k+1)            = [%s %s %s %s]', f(xn(1)), f(xn(2)), f(xn(3)), f(xn(4)))};
end

function L = texto_diseno(S)
c = S.cfg;
pol = S.polos; [~, o] = sort(abs(pol), 'descend'); pol = pol(o);
ps = cell(1, numel(pol));
for i = 1:numel(pol)
    if abs(imag(pol(i))) > 1e-9, ps{i} = sprintf('%.4f%+.4fi', real(pol(i)), imag(pol(i)));
    else, ps{i} = sprintf('%.5f', real(pol(i))); end
end
if S.rho < 1, est = 'ESTABLE (rho < 1)'; else, est = 'INESTABLE (rho >= 1)'; end
if S.tipo == 3, Kt = S.Kz; else, Kt = S.K; end
L = {S.nombre, ...
     sprintf('Q = diag(%.3g Q0_th, %.3g Q0_al, 0, 0)', c.qth, c.qal), ...
     sprintf('R = %.3g x 0.01 = %.4g', c.rr, S.R), ...
     sprintf('Ts = %g ms   N = %d   retardo = %s', 1e3*S.Ts, S.N, si_no(S.retardo)), ...
     'Ganancia:', ['  ' sprintf('%.3f  ', Kt)], ...
     'Polos de lazo cerrado (z):'};
for i = 1:numel(ps), L{end + 1} = ['  ' ps{i}]; end %#ok<AGROW>
L = [L, {sprintf('rho = %.5f  -> %s', S.rho, est), ...
     sprintf('Ts crítico con 1 retardo: %.2f ms', 1e3*S.Ts_c), ...
     sprintf('|u_c(0)| C1/C2: %.2f / %.2f V', abs(S.K*[0; 0.05; 0; 0]), abs(S.K*[0; 0.35; 0; 0])), ...
     sprintf('Masa real: %+d %% (%.4f kg)', c.mp, S.pS.mp)}];
end

function L = texto_metricas(S)
sim = S.sim; k = sim.k; Ts = S.Ts;
if k == 0, L = {'Sin datos todavía.'}; return; end
X = sim.X(1:k + 1, :); U = sim.U(1:k); UC = sim.UC(1:k);
Q0 = diag([1/(pi/4)^2, 1/(pi/36)^2, 0, 0]); R0 = 0.01;
c = sum((X*Q0).*X, 2);
J = Ts*(sum(c) - (c(1) + c(end))/2) + R0*Ts*sum(U.^2);
fuera = find(abs(X(:, 2)) > 0.02, 1, 'last');
if isempty(fuera), tb = 0; else, tb = fuera*Ts; end
L = {sprintf('t                = %.3f s', k*Ts), ...
     sprintf('J acumulado      = %.5f', J), ...
     '  (con Q0 y R0 nominales)', ...
     sprintf('max |u_c|        = %.2f V', max(abs(UC))), ...
     sprintf('saturación       = %.1f %% del tiempo', 100*mean(abs(UC) > 10)), ...
     sprintf('max |theta|      = %.3f rad', max(abs(X(:, 1)))), ...
     sprintf('|alfa| actual    = %.4f rad', abs(X(end, 2))), ...
     sprintf('en banda |alfa|<0.02 desde t = %.3f s', tb), ...
     sprintf('golpes aplicados = %d', numel(sim.golpes))};
if sim.terminado && strcmp(sim.motivo, 'fin') && ~isinf(S.esc.T) && isempty(sim.golpes)
    m = metricas_qube(registro(sim, S.esc));
    L = [L, {'', '--- Métricas oficiales (kit) ---', sprintf('éxito = %s', si_no(m.exito)), ...
             sprintf('J = %.5f', m.J), ts_texto(m.ts)}];
elseif sim.terminado && strcmp(sim.motivo, 'cayo')
    L = [L, {'', 'RESULTADO: el péndulo cayó (fracaso)'}];
end
end

%% =====================================================================================
%  Utilidades de la interfaz
%  =====================================================================================
function h = fila_popup(par, y, etiqueta, opciones, v)
bg = get(par, 'BackgroundColor');
uicontrol(par, 'Style', 'text', 'String', etiqueta, 'Units', 'normalized', 'Position', [0.04 y 0.92 0.025], ...
    'HorizontalAlignment', 'left', 'BackgroundColor', bg, 'FontWeight', 'bold');
h = uicontrol(par, 'Style', 'popupmenu', 'String', opciones, 'Value', v, 'Units', 'normalized', ...
    'Position', [0.04 y - 0.027 0.92 0.03]);
end

function [h, ht] = fila_slider(par, y, etiqueta, vmin, vmax, v)
bg = get(par, 'BackgroundColor');
uicontrol(par, 'Style', 'text', 'String', etiqueta, 'Units', 'normalized', 'Position', [0.04 y 0.6 0.025], ...
    'HorizontalAlignment', 'left', 'BackgroundColor', bg, 'FontWeight', 'bold');
ht = uicontrol(par, 'Style', 'text', 'String', '', 'Units', 'normalized', 'Position', [0.64 y 0.32 0.025], ...
    'HorizontalAlignment', 'right', 'BackgroundColor', bg, 'ForegroundColor', [0.1 0.3 0.7], 'FontWeight', 'bold');
h = uicontrol(par, 'Style', 'slider', 'Min', vmin, 'Max', vmax, 'Value', v, 'Units', 'normalized', ...
    'Position', [0.04 y - 0.025 0.92 0.025]);
end

function actualizar_etiquetas(H)
set(H.qth_txt, 'String', sprintf('x %.3g', 10^get(H.qth, 'Value')));
set(H.qal_txt, 'String', sprintf('x %.3g', 10^get(H.qal, 'Value')));
set(H.rr_txt, 'String', sprintf('x %.3g', 10^get(H.rr, 'Value')));
set(H.mp_txt, 'String', sprintf('%+d %%', round(get(H.mp, 'Value'))));
end

function v = valor_Ts(H)
o = [1 2 5 10 14 16 20]*1e-3; v = o(get(H.Ts, 'Value'));
end

function v = valor_N(H)
o = [512 1024 2048 4096]; v = o(get(H.N, 'Value'));
end

function v = valor_vel(H)
o = [0.1 0.25 0.5 1 2 4]; v = o(get(H.vel, 'Value'));
end

function s = ts_texto(ts)
if isempty(ts), s = 'ts = no se establece'; else, s = sprintf('ts = %.3f s', ts); end
end

function s = si_no(b)
if b, s = 'sí'; else, s = 'no'; end
end

function f = fuente_mono()
f = 'Courier New';
if ispc, f = 'Consolas'; end
end

function pos = posicion_inicial()
scr = get(0, 'ScreenSize');
w = min(1500, scr(3) - 40); h = min(860, scr(4) - 90);
pos = [max(10, (scr(3) - w)/2), max(40, (scr(4) - h)/2), w, h];
end

%% =====================================================================================
%  Prueba: el lazo paso a paso reproduce kit/simular_qube.m
%  =====================================================================================
function prueba_equivalencia()
d = diseno_base_qube(); p = parametros_qube();
[A, B] = lineal_qube(p);
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, d.Q0, d.R0, p.Ts);
[~, K] = dare_sda(Ad, Bd, Qd, Rd, Nd);
fprintf('Prueba de equivalencia con kit/simular_qube.m (K DARE, Ts = 2 ms, semilla 1)\n');
for nm = {'C1', 'C2', 'C3b'}
    for ret = [0 1]
        esc = escenario_qube(nm{1});
        Lk = simular_qube(controlador_lineal(K), estimador_base(d), esc, struct('semilla', 1, 'retardo', ret));
        S = struct('pS', p, 'pN', p, 'Ts', p.Ts, 'N', p.N, 'tipo', 1, 'K', K, 'Kz', zeros(1, 5), ...
                   'retardo', ret == 1, 'ruido', true, 'esc', esc);
        sim = iniciar_sim(esc, p, p.Ts, estimador_base(d));
        while ~sim.terminado, sim = paso(sim, S); end
        r = registro(sim, esc);
        e = max(max(abs(r.x - Lk.x(1:size(r.x, 1), :))));
        m1 = metricas_qube(Lk); m2 = metricas_qube(r);
        fprintf('  %-4s retardo %d: max|x_interfaz - x_kit| = %.1e   J kit = %.5f   J interfaz = %.5f\n', ...
            nm{1}, ret, e, m1.J, m2.J);
    end
end
end

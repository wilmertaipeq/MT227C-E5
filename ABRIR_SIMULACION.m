%% ABRIR_SIMULACION — Péndulo de Furuta QUBE-Servo 2, encargo E5 (MT227C 2026-2)
% Punto de partida para ver y entender la simulación. No necesita Python ni Git.
% >>> Para la INTERFAZ INTERACTIVA en tiempo real escribe en la Command Window:  INTERFAZ_QUBE_E5
%
% CÓMO USARLO
%   1. En MATLAB, la "Current Folder" debe ser ESTA carpeta (la que contiene este archivo).
%   2. Ejecuta sección por sección con Ctrl+Enter (o todo con F5 / botón Run).
%   Cada sección dice qué hace y qué debería salir.
%
% Qué se simula: la planta NO lineal del péndulo (kit oficial del curso), controlada en digital
% (Ts = 2 ms) con la ganancia K_DARE del grupo; los ángulos se miden con encoders de 2048
% cuentas y las velocidades las estima el filtro de Kalman base del kit; la tensión se satura
% en ±10 V y hay ruido de par. Es lo mismo que usan los escenarios C1–C4 del informe.

%% 0) Preparar MATLAB
clear; close all; clc
raiz = config_rutas();                 % agrega kit/ y src/ al path (si falla: no estás en esta carpeta)
fprintf('Carpeta del proyecto: %s\n', raiz);

%% 1) Planta y controlador
p = parametros_qube();                 % parámetros del QUBE (Ts = 0.002 s, Vmax = 10 V, ...)
d = diseno_base_qube();                % diseño base del kit: Q0, R0, K0 y filtro base L0
[A, B] = lineal_qube(p);               % modelo lineal de 4 estados  x = [theta; alpha; dtheta; dalpha]
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, d.Q0, d.R0, p.Ts);   % discretización ZOH + costo exacto
[~, K] = dare_sda(Ad, Bd, Qd, Rd, Nd); % ganancia óptima digital (DARE)
fprintf('Autovalores de A: %s rad/s  (9.95 = el péndulo cae: inestable)\n', mat2str(eig(A)', 4));
fprintf('K_DARE = %s   (u = -K x)\n', mat2str(K, 5));
% Debe salir aprox. K_DARE = [-11.977 172.93 -6.1764 9.5704]

%% 2) Simular el escenario C1 (péndulo inclinado 0.05 rad, se debe estabilizar)
ctrl = controlador_lineal(K);          % u_c = -K x_hat
est  = estimador_base(d);              % filtro de Kalman base del kit (estima las velocidades)
esc  = escenario_qube('C1');           % otros: 'C2' (0.35 rad, satura), 'C3', 'C3b' (impulsos)
L = simular_qube(ctrl, est, esc, struct('semilla', 1));
m = metricas_qube(L);
fprintf('C1: éxito = %d, J = %.5f, ts = %.3f s, max|u_c| = %.2f V, max|theta| = %.3f rad\n', ...
    m.exito, m.J, m.ts, m.max_uc, m.max_theta);
% Debe salir: éxito = 1, J = 0.03279, ts = 0.118 s, max|u_c| = 8.49 V
% (en otra PC J puede variar un poco por la cuantización de los encoders)

%% 3) Gráficas: ángulos, estimación y tensión
figure('Name', 'C1 con K_DARE', 'Color', 'w');
subplot(3, 1, 1); plot(L.t, L.x(:, 2), 'r', L.t(1:end-1), L.xh(:, 2), 'k:'); grid on
ylabel('\alpha [rad]'); legend('real', 'estimado'); title('Péndulo (0 = arriba)');
subplot(3, 1, 2); plot(L.t, L.x(:, 1)); grid on; ylabel('\theta [rad]'); title('Brazo');
subplot(3, 1, 3); stairs(L.t(1:end-1), [L.uc, L.u]); grid on
ylabel('u [V]'); xlabel('t [s]'); legend('calculada u_c', 'aplicada (saturada)'); title('Tensión');

%% 4) Animación 3D (se reproduce en tiempo real; cierra la ventana para seguir)
animar_qube(L);

%% 5) Visor interactivo: compara el diseño base K0 con K_DARE en el escenario C2
esc2 = escenario_qube('C2');
L0  = simular_qube(controlador_lineal(d.K0), est, esc2, struct('semilla', 1));
L2  = simular_qube(ctrl, est, esc2, struct('semilla', 1));
animar_qube_interactivo({L0, L2}, {'Diseño base K0', 'K_DARE (grupo)'});
% Controles: Reproducir/Pausa (barra espaciadora), deslizador, velocidad, vistas 3D.

%% 6) Prueba tú: una muestra de retardo (E5.2)
% Con retardo la ganancia sin compensar se vuelve inestable desde Ts = 14.6 ms; a 2 ms sigue estable.
Lr = simular_qube(ctrl, est, esc, struct('semilla', 1, 'retardo', 1));
mr = metricas_qube(Lr);
fprintf('C1 con 1 muestra de retardo: éxito = %d, J = %.5f (sin retardo %.5f)\n', mr.exito, mr.J, m.J);

%% 7) Prueba tú: cambiar un parámetro con la herramienta de la defensa
% Predice primero qué pasará y luego ejecuta. Ejemplos (ver defensa/LEEME.md):
addpath(fullfile(raiz, 'defensa'));
cambio_parametro('R0', 0.1, 'graficar', false);      % control 10 veces más caro
% cambio_parametro('Ts', 0.016, 'retardo', 1, 'escenarios', {'C1'})   % por encima del Ts crítico: falla

%% 8) (Opcional) Todo el encargo desde cero
% run_all        % usa las cachés; necesita Python con numpy, scipy, sympy y matplotlib (ver GUIA_SIMULADOR_INTERACTIVO.pdf)
% run_all(true)  % recalcula todo (~5 min)

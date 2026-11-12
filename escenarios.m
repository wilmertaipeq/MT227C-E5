function E = escenarios(regenerar_c4, videos)
%ESCENARIOS Escenarios comunes C1-C4 con el mejor diseño del grupo (E5): ganancia de la DARE
%   con el costo muestreado exacto a Ts = 2 ms (K_dare), filtro base, saturación, cuantización,
%   ruido base, simulador oficial del kit. C5 no aplica a E5.
%   También se simula el diseño base K0 en C1-C3b como referencia.
%   regenerar_c4 = true recalcula el Monte Carlo de 200 plantas (si no, usa cache/c4.mat).
%   videos = true genera videos/C1.mp4 y videos/C2.mp4 con animar_qube del kit.
if nargin < 1, regenerar_c4 = false; end
if nargin < 2, videos = true; end
raiz = config_rutas();
p = parametros_qube(); d = diseno_base_qube();
[A, B] = lineal_qube(p);
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, d.Q0, d.R0, p.Ts);
[~, Kd] = dare_sda(Ad, Bd, Qd, Rd, Nd);
ctrl = controlador_lineal(Kd); est = estimador_base(d);
E.K = Kd;
dt = fullfile(raiz, 'trayectorias'); if ~exist(dt, 'dir'), mkdir(dt); end
nom = {'C1', 'C2', 'C3', 'C3b'};
for i = 1:numel(nom)
    esc = escenario_qube(nom{i});
    L = simular_qube(ctrl, est, esc, struct('semilla', 1));
    m = metricas_qube(L);
    E.(esc.nombre) = m; E.logs.(esc.nombre) = L;
    exportar_trayectoria(L, fullfile(dt, [esc.nombre '.csv']));
    mb = metricas_qube(simular_qube(controlador_lineal(d.K0), est, esc, struct('semilla', 1)));
    E.base.(esc.nombre) = mb;
end
arch = fullfile(raiz, 'cache', 'c4.mat');
if ~regenerar_c4 && exist(arch, 'file')
    load(arch, 'r4');
    if norm(r4.K - Kd) > 1e-9*norm(Kd), error('escenarios: la caché de C4 corresponde a otra ganancia; ejecutar run_all(true).'); end
else
    r4 = resumen_c4(ctrl, est, 200);
    r4.K = Kd;
    save('-v7', arch, 'r4');
end
E.C4 = r4;
E.C5 = struct('estado', 'no_aplica');
if videos
    dv = fullfile(raiz, 'videos'); if ~exist(dv, 'dir'), mkdir(dv); end
    if exist('OCTAVE_VERSION', 'builtin'), addpath(fullfile(raiz, 'compat_octave')); end
    for nmb = {'C1', 'C2'}
        animar_qube(E.logs.(nmb{1}), struct('archivo', fullfile(dv, [nmb{1} '.mp4']), 'tiempo_real', false));
        close all;
    end
end
fprintf('--- Escenarios (K_dare, Ts = 2 ms) ---\n');
for i = 1:numel(nom)
    m = E.(strrep(nom{i}, 'C3B', 'C3b')); mb = E.base.(strrep(nom{i}, 'C3B', 'C3b'));
    fprintf('%-4s %-5s J = %.5f (base %.5f)  ts = %s s  max|u_c| = %.2f V  max|u| = %.2f V  sat %.3f  max|theta| = %.3f\n', ...
        nom{i}, m.estado, m.J, mb.J, num2str(m.ts), m.max_uc, m.max_u, m.frac_sat, m.max_theta);
end
fprintf('C4: %d/%d exitosos (tasa %.3f); J medio %.5f, p95 %.5f\n', r4.n_exito, r4.n, r4.tasa_exito, r4.J.media, r4.J.p95);
end

function run_all(regenerar)
%RUN_ALL Regenera todos los resultados del encargo E5 desde un entorno limpio.
%   run_all()       usa las cachés de los Monte Carlo largos (cache/e5_4_lotes.mat, cache/c4.mat)
%   run_all(true)   recalcula también esos Monte Carlo (semillas fijas: ver results.json/semillas)
%   Produce: results.json, datos/*.json, trayectorias/C*.csv, videos/C1.mp4 y C2.mp4,
%   figuras/*.pdf (python/figuras.py), datos/verificacion_python.json (python/verificacion_independiente.py),
%   datos/verificacion_referencias.txt e informe/numeros.tex (macros con todos los números del informe).
%   Para compilar los informes: cd informe; latexmk -pdf informe_E5.tex anexo_IA_E5.tex resumen_en_E5.tex
%   Probado en GNU Octave 8.4.0 (gráficos fltk sobre Xvfb para los videos); escrito para MATLAB R2021a+.
if nargin < 1, regenerar = false; end
t0 = tic;
raiz = config_rutas();
cd(raiz);
dd = fullfile(raiz, 'datos'); if ~exist(dd, 'dir'), mkdir(dd); end
dc = fullfile(raiz, 'cache'); if ~exist(dc, 'dir'), mkdir(dc); end
es_octave = exist('OCTAVE_VERSION', 'builtin') > 0;
if es_octave, soft = ['GNU Octave ' OCTAVE_VERSION]; else, soft = ['MATLAB ' version]; end

% ---------- 0. Python (python3, python o py, según el sistema) ----------
py = '';
for c = {'python3', 'python', 'py'}
    [st, ~] = system([c{1} ' -c "import numpy, scipy, sympy, matplotlib"']);
    if st == 0, py = c{1}; break; end
end
if isempty(py)
    warning('run_all: no se encontró Python 3 con numpy, scipy, sympy y matplotlib; se omiten las figuras y la verificación independiente.');
else
    fprintf('Python: %s\n', py);
end
% ---------- 0b. modelo propio y pruebas con respuesta conocida ----------
if ~isempty(py)
    system([py ' -I python/deduccion_modelo.py']);
end
M = modelo_verificacion();
T = pruebas_conocidas();
% ---------- 1. incisos ----------
R1 = e5_1_muestreo();
R2 = e5_2_retardo();
R3 = e5_3_qlearning();
R4 = e5_4_realista(regenerar);
R5 = e5_5_seguridad();
% ---------- 2. escenarios C1-C4 ----------
E = escenarios(regenerar, true);
E = rmfield(E, 'logs');
% ---------- 3. datos para figuras e informe ----------
guardar_json(fullfile(dd, 'modelo.json'), M);
guardar_json(fullfile(dd, 'pruebas_conocidas.json'), T);
guardar_json(fullfile(dd, 'e5_1.json'), R1);
guardar_json(fullfile(dd, 'e5_2.json'), R2);
guardar_json(fullfile(dd, 'e5_3.json'), R3);
guardar_json(fullfile(dd, 'e5_4.json'), R4);
guardar_json(fullfile(dd, 'e5_5.json'), R5);
guardar_json(fullfile(dd, 'escenarios.json'), E);
% ---------- 4. results.json (Anexo A) ----------
p = parametros_qube(); d = diseno_base_qube();
[A, B, A5, B5] = lineal_propio(p);
r.grupo = ['MT227C 2026-2, encargo E5 (control óptimo digital): Taipe Quispe, Wilmer Gianpier; ' ...
           'Pacheco Rodriguez, Flor Arashely; Rojas Zelada, Elvis Janpieer; Zárate Manchay, Rosa Illari'];
r.encargo = 'E5';
r.software = struct('simulacion', soft, 'kit', 'kit_MT227C_L3L4_v1.1.1', ...
    'figuras_y_verificacion', 'Python 3 con numpy, scipy, sympy y matplotlib (ver README)');
r.semillas = struct('escenarios_ruido', 1, 'C4_planta', '1000 + i', 'C4_ruido', 'i', ...
    'modelo_estados_aleatorios', 2026, 'e5_3_exploracion_lineal', 21, 'e5_3_repeticiones', 101:120, ...
    'e5_3_kit', [31, 33], 'e5_4_ruido', 1:20, 'e5_4_exploracion', 101:120, ...
    'e5_5_linea_exploracion', 201:210, 'e5_5_linea_ruido', 1:10);
r.A = filas(A); r.B = filas(B); r.eig_A = filas(sort(eig(A))); r.A5 = filas(A5); r.B5 = filas(B5);
r.polo_electrico = M.polo_electrico;
r.K0 = filas(d.K0); r.L_base = filas(d.L0);
% claves del encargo E5
if isempty(R2.Ts_critico)
    r.Ts_critico_retardo = []; r.Ts_critico_retardo_estado = 'no_encontrado';
else
    r.Ts_critico_retardo = R2.Ts_critico; r.Ts_critico_retardo_estado = 'ok';
end
r.K_dare = filas(R3.Ka);
r.K_qlearning = filas(R3.K_qlearning);
r.muestras_convergencia = R3.muestras_convergencia;
r.costo_exploracion = R5.costo_exploracion;
% detalle adicional del encargo (no exigido por el validador)
r.e5_detalle = struct( ...
    'Ts_muestreo', p.Ts, ...
    'J_continuo_C1', R1.Jcont, 'J_dare_exacto_2ms', R1.Ts2.Ja, 'J_dare_aprox_2ms', R1.Ts2.Jb, ...
    'J_K0_emulada_2ms', R1.Ts2.Jc, 'Ts_inestable_K0_emulada', R1.Ts_inestable_c, ...
    'Ts_critico_retardo_K0', R2.Ts_critico_K0, 'K_retardo_2ms', filas(R2.Ts2.Kz), ...
    'aumento_costo_retardo_redisenado_2ms', R2.Ts2.inc_aug, 'aumento_costo_retardo_sin_comp_2ms', R2.Ts2.inc_unc, ...
    'err_K_qlearning', R3.err_K_qlearning, 'N_por_iteracion_convergencia', R3.N_optimo, ...
    'K_qlearning_retardo', filas(R3.kit_retardo.K), 'err_K_qlearning_retardo', R3.kit_retardo.err, ...
    'K_qlearning_realista', filas(R4.K_realista), 'err_K_qlearning_realista', R4.err_K_realista, ...
    'costo_exploracion_teorico', R5.dJ_teorico(R5.sigs == 2), 'sig_exploracion', 2, 'T_exploracion', 5);
for nm = {'C1', 'C2', 'C3', 'C3b'}
    r.(nm{1}) = E.(nm{1});
end
c4 = rmfield(E.C4, {'factores', 'K'});
c4.semillas = struct('planta', c4.semillas_planta, 'ruido', c4.semillas_ruido);
r.C4 = c4;
r.C5 = E.C5;
guardar_json(fullfile(raiz, 'results.json'), r);
[ok, errores] = validar_results(fullfile(raiz, 'results.json'), 'E5');
if ~ok, warning('run_all: results.json no superó el validador.'); disp(errores); end
% ---------- 5. figuras y verificación independiente (Python) ----------
if ~isempty(py)
    system([py ' -I python/verificacion_independiente.py']);
    system([py ' -I python/figuras.py']);
    system([py ' -I python/verificar_referencias.py']);     % sin red: "no verificado (fallo de red)"
    system([py ' -I python/macros_informe.py']);            % informe/numeros.tex desde results.json
end
fprintf('run_all terminado en %.1f min.\n', toc(t0)/60);
end

function c = filas(M)
%FILAS Matriz como lista de filas en JSON (Anexo A).
c = num2cell(M, 2);
end

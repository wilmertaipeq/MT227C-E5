# MT227C 2026-2 — Laboratorio Calificado N.° 3 y N.° 4 — Encargo E5

**Control óptimo digital: muestreo, retardo y regulador aprendido de datos** (péndulo de Furuta QUBE-Servo 2).

## Cómo regenerar todo

```matlab
run_all          % usa las cachés de los Monte Carlo largos (cache/*.mat, semillas fijas)
run_all(true)    % recalcula también los Monte Carlo (E5.4: 80 experimentos; C4: 200 plantas)
```

Después, para compilar los informes:

```bash
cd informe
latexmk -pdf informe_E5.tex anexo_IA_E5.tex resumen_en_E5.tex
```

`run_all` produce `results.json` (validado con `validar_results(...,'E5')` del kit), `datos/*.json`,
`trayectorias/C1.csv`, `C2.csv`, `C3.csv` y `C3b.csv`, `videos/C1.mp4` y `C2.mp4` (con `animar_qube` del kit),
`figuras/*.pdf`, la verificación independiente (`datos/verificacion_python.json`), la verificación de referencias
(`datos/verificacion_referencias.txt`) e `informe/numeros.tex`. Este último contiene las macros con **todos** los números
del informe, leídos de `results.json`, así que ningún número se escribe a mano.

## Software usado

| Componente | Versión |
|---|---|
| GNU Octave (desarrollo; los resultados oficiales son de MATLAB) | 8.4.0 (conda-forge), gráficos `fltk` sobre Xvfb para los videos |
| MATLAB (ejecución oficial) | R2021a (sin toolboxes) |
| Kit del curso | `kit_MT227C_L3L4_v1.1.1` (en `kit/`, sin modificar) |
| Python | 3.x con numpy 2.5, scipy 1.18, sympy 1.14 y matplotlib |
| ffmpeg | solo para videos en Octave (`compat_octave/VideoWriter.m`) |
| LaTeX | TeX Live 2023 (pdflatex) |

Tiempo de `run_all(true)`: unos 5 min en MATLAB R2021a (unos 30 min en Octave). Las cachés `cache/*.mat` se generaron en MATLAB; Octave da otros números aleatorios con la misma semilla.

## Estructura

| Ruta | Contenido |
|---|---|
| `run_all.m` | Punto de entrada único |
| `modelo_verificacion.m`, `python/deduccion_modelo.py` | Modelo propio (Euler-Lagrange, 5 y 4 estados) y su verificación |
| `pruebas_conocidas.m` | Pruebas con respuesta conocida de E5 |
| `e5_1_muestreo.m` … `e5_5_seguridad.m` | Incisos E5.1 a E5.5 |
| `escenarios.m` | C1-C4 con el mejor diseño (`K_dare`, 2 ms); C5 no aplica |
| `src/` | Funciones del grupo: Van Loan, DARE por doblamiento, Hewer, Lyapunov, Q-learning, controladores |
| `python/` | Figuras, verificación independiente con SciPy, referencias, macros del informe |
| `compat_octave/` | Sustituto de `VideoWriter` para Octave (no se usa en MATLAB) |
| `informe/` | Fuentes LaTeX: informe técnico, anexo de IA y resumen en inglés |

## Semillas

Ruido de los escenarios: semilla 1. C4: planta `1000 + i`, ruido `i`. E5.4: ruido 1-20, exploración 101-120.
E5.5 en línea: exploración 201-210, ruido 1-10. Todas están también en `results.json` → `semillas`.

## Pendientes del grupo antes de entregar

Ya están hechos: la portada, el registro de predicciones (Anexo B), la corrida oficial en MATLAB, los videos y la
comprobación de los DOI en Crossref. Falta:

1. Que cada integrante lea sus fuentes (`LECTURA_FUENTES.md`), marque `respaldo revisado` en
   `python/verificar_referencias.py` y suba sus cambios con su propia cuenta.
2. Completar "Qué hizo el grupo" en `informe/anexo_IA_E5.tex` y exportar las conversaciones con la IA a `ia/`.
3. Recompilar los PDF, entregar y preparar la defensa (`defensa/LEEME.md`).

# Defensa individual (L4)

Hay dos versiones del banco de preguntas, una en cada cuenta de Claude que usó el grupo. Cada una solo se abre
desde su cuenta:

- Cuenta principal (actualizada el 16/11/2026 con las correcciones del 13–15/11 y con los resultados de
  `cambio_parametro.m`): https://claude.ai/artifact/2f8FB5NKbsMfhsjtdvAfFp
- Segunda cuenta (versión del 15/11/2026): https://claude.ai/artifact/81wj6D9EiTHFgQDfwyrDJm

Para que todos puedan estudiarlo, conviene exportar las dos a PDF y guardarlas aquí, en `defensa/`.
El banco de la segunda cuenta ya está exportado aquí como `banco_preguntas_defensa.md` (22/11). Falta exportar el de
la cuenta principal.

Guía de estudio completa (teoría desde cero y aplicación inciso por inciso): `Guia_estudio_E5.pdf`.
Sus fuentes LaTeX y el script de las figuras están en `guia_fuente/`. Los scripts de SciPy que dan las cifras de
predicción del banco están en `verificaciones_python/`.

Cada integrante escribe aquí sus propias notas de estudio en `<apellido>.md` y las sube con su cuenta de Git.

## Herramienta para las preguntas de "cambio de parámetro": `cambio_parametro.m`

El docente puede cambiar Q, R, Ts, la resolución del encoder o un parámetro de la planta, pedir la
predicción y **luego ejecutar**. Este script hace esa ejecución en segundos y la compara con el diseño
base (K de la DARE con costo muestreado exacto, Ts = 2 ms, filtro base del kit). No forma parte de
`run_all` y no cambia `results.json`.

Primero di tu predicción (dirección y porqué) y después ejecuta. En MATLAB, desde `02_Proyecto`:

```matlab
addpath('defensa')
cambio_parametro('R0', 0.1)                          % control más caro
cambio_parametro('Q0', diag([1/(pi/4)^2, 10/(pi/36)^2, 0, 0]))
cambio_parametro('Ts', 0.01)                         % rediseña K y el filtro para el nuevo Ts
cambio_parametro('N', 1024)                          % resolución del encoder [cuentas/rev]
cambio_parametro('mp', 0.024*1.2)                    % planta real distinta, K nominal
cambio_parametro('mp', 0.024*1.2, 'redisenar', true) % ... o rediseñado con la planta nueva
cambio_parametro('retardo', 1, 'escenarios', {'C1','C3','C3b'})
cambio_parametro('Ts', 0.016, 'retardo', 1, 'escenarios', {'C1'})   % por encima de Ts crítico
```

Imprime K, el radio espectral, el Ts crítico con una muestra de retardo, |u_c(0)| en C1 y C2 y, para
cada escenario, éxito, J (con Q0 y R0 nominales, comparable entre casos), max|u_c|, saturación,
max|θ| y tiempo de establecimiento. También grafica α, θ y u (base frente a cambio); usa
`'graficar', false` para omitirlo. Al final comprueba que el filtro base reconstruido coincide con el
`L0` del kit.

**Cuidado al comparar J:** con encoders cuantizados, el lazo es muy sensible. Cambiar las matrices
del filtro en 10⁻¹⁶ (redondeo) altera J de C1 en ~1 %, porque basta que un nivel del encoder cambie en
algún instante. Por eso, cuando no cambian ni la planta, ni Ts, ni el encoder, el script usa el filtro
del kit tal cual, y el caso base reproduce `results.json`. Diferencias de J menores que ~2 % entre
casos son ruido numérico: hay que fijarse en las tendencias claras (Ts crítico, saturación, éxito).

Resultados de prueba (Octave, 15/11/2026; en MATLAB el ruido aleatorio es otro y los J cambian un poco):

| Cambio | Resultado principal |
| --- | --- |
| R0 × 10 | K_α 173 → 71; Ts crítico 14.60 → 25.66 ms; C2: max\|u_c\| 60 → 25 V |
| Peso de α × 10 | K_α 173 → 399; Ts crítico 8.26 ms; C1 satura (19.6 V) pero se establece en 0.02 s |
| Ts = 10 ms | K_α 140; C1 y C2 siguen estables |
| Ts = 16 ms con retardo | ρ = 1.039 > 1: C1 falla (satura el 31 % del tiempo) |
| N = 4096 / 2048 / 1024 / 512 | J de C1 = 0.031 / 0.033 / 0.038 / 0.059. Con 512, C1 falla por poco (\|α̇\| final 0.218 > 0.2 rad/s); en MATLAB también falla (J = 0.056) |
| mp + 20 % | Con K nominal C1 y C2 siguen bien; rediseñar casi no cambia K (K_α 170) |

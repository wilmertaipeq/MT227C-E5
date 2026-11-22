# Verificaciones en Python usadas por la IA (segunda cuenta, 13–15/11/2026)

Scripts independientes de MATLAB (SciPy) con los que se comprobaron los resultados y se calcularon las cifras de
predicción del banco de defensa. **No** forman parte de `run_all` ni del informe. Todos reciben la ruta de
`results.json` (de donde toman A y B) y usan Q0 = diag((π/4)⁻², (π/36)⁻², 0, 0) y R0 = 0.01.

| Script | Qué calcula | Uso |
| --- | --- | --- |
| `chk_e51.py` | Diseños (a) y (b) de E5.1 y su brecha de costo para varios Ts | `python chk_e51.py ../../results.json` |
| `chk_gap.py` | Pendiente de la brecha (b)−(a): ≈ 7.8 con Q0; ≈ 2 si se penalizan las velocidades | `python chk_gap.py ../../results.json` |
| `chk_sim.py` | K a 2 ms y Ts crítico con retardo para R0 y R0×10 (simulacro de defensa) | `python chk_sim.py ../../results.json` |
| `whatif.py` | Tabla de cambios de parámetro (K, \|u_c(0)\|, pérdidas por muestreo, Ts crítico, iteraciones de Hewer, dos retardos) | `python whatif.py ../../results.json` |

Para ejecutar el cambio en el simulador no lineal del kit (lo que se haría en la defensa), usar
`defensa/cambio_parametro.m` en MATLAB.

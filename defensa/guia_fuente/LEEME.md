# Fuentes de la guía de estudio (`../Guia_estudio_E5.pdf`)

Guía de 28 páginas preparada con asistencia de IA (segunda cuenta, 15/11/2026; ver `ia/sesion_segunda_cuenta_13-22nov.md`).
Parte I: teoría desde cero (15 capítulos). Parte II: aplicación a cada inciso. Apéndices: formulario, números clave y glosario.

| Archivo | Contenido |
| --- | --- |
| `guia.tex` | Documento principal: preámbulo, estilos de los recuadros, portada; incluye las partes |
| `parte0.tex` | Mapa de lectura y relación con las unidades MT227B |
| `parte1a.tex` | Caps. 1–7: espacio de estados, estabilidad, realimentación, controlabilidad, observador/Kalman, Lyapunov, LQR |
| `parte1b.tex` | Caps. 8–11: muestreo y discretización, DARE, costo exacto (Van Loan), retardo |
| `parte1c.tex` | Caps. 12–15: Hewer, Q-learning, datos reales (errores en las variables, IV, ID), exploración |
| `parte2.tex` | Aplicado al proyecto: sistema, modelo, E5.1–E5.5, escenarios, tabla fórmula → archivo |
| `apendice.tex` | Formulario, números clave, glosario |
| `fig_guia.py` | Genera `fig/g*.pdf` con el modelo real (lee `../../results.json` y `../../datos/e5_3.json`) |
| `fig/` | Gráficas generadas. Las figuras del informe se toman de `../../figuras/` |

Para regenerar (desde esta carpeta, con Python 3 + numpy, scipy y matplotlib y una distribución LaTeX):

```bash
python fig_guia.py
latexmk -pdf guia.tex
```

Si se cambian cifras del proyecto, revisa a mano las cifras escritas en `parte2.tex` y `apendice.tex`: la guía es
material de estudio y **no** usa las macros de `informe/numeros.tex`.

# Banco de preguntas de defensa — MT227C E5

Versión del 15/11/2026 (conteo del registro actualizado el 22/11). Copia en Markdown del documento de Claude creado
en la segunda cuenta (https://claude.ai/artifact/81wj6D9EiTHFgQDfwyrDJm), que desde otras cuentas no se puede abrir.
La cuenta principal tiene otra versión, actualizada el 16/11 (https://claude.ai/artifact/2f8FB5NKbsMfhsjtdvAfFp);
los contenidos se solapan y ambas incluyen las correcciones de las entradas 24, 25 y 28. Preparado con asistencia de IA (ver `informe/anexo_IA_E5.tex`).

## Cómo usar este banco

La defensa es individual, dura 15 minutos y es el último día de la semana 14. Cubre tu subsección y otra que elige el
docente. Se califica así (L4, 20 puntos):

| Parte de la defensa | Puntos | Qué preparar |
| --- | --- | --- |
| Predicción ante un cambio de parámetro | 6 | La dirección del cambio y su orden de magnitud, antes de ejecutar |
| Deducción y explicación de un resultado propio | 6 | Las ecuaciones de tu subsección, en pizarra y sin apuntes |
| Localización en el código y reproducción de una verificación | 4 | Abrir el archivo, señalar la línea y correr la comprobación |
| Dominio de una subsección elegida por el docente | 4 | Las preguntas transversales del final y los números clave |

Método sugerido:

1. Responde cada pregunta en voz alta **antes** de leer la respuesta.
2. En las predicciones, di primero la dirección (sube o baja) y el porqué; el número exacto vale menos que el razonamiento.
3. Abre MATLAB y ubica tú mismo cada línea de código que se menciona; el docente puede pedirlo en vivo.
4. Practica en parejas: uno pregunta la subsección del otro.

**Herramienta para ejecutar el cambio en vivo.** `defensa/cambio_parametro.m`. Primero di tu predicción y después
ejecuta, por ejemplo `cambio_parametro('R0', 0.1)`, `cambio_parametro('N', 1024)` o
`cambio_parametro('Ts', 0.016, 'retardo', 1)`. Recalcula K, el radio espectral y el Ts crítico, simula los escenarios
en el kit y los compara con el diseño base. Instrucciones en `defensa/LEEME.md`. Cuidado al comparar J: con encoders
cuantizados, una diferencia de 1e-16 en el filtro ya cambia J de C1 en ~1 %, así que las diferencias menores que ~2 %
son ruido numérico; fíjate en las tendencias claras (Ts crítico, saturación, éxito).

Los números de las predicciones se calcularon con el modelo lineal (Python/SciPy, `defensa/verificaciones_python/whatif.py`)
a partir de `results.json`. No están en el informe: sirven para estudiar, no para citarlos como resultados.

## Taipe — Modelo, pruebas conocidas y E5.1

Idea central: muestrear a 2 ms casi no cuesta nada (+0.036 % con la DARE exacta), y ningún Ts puede destruir la
controlabilidad porque todos los autovalores de A son reales.

### Predicciones ante un cambio (6 pts)

| Cambio que propone el docente | Qué pasa | Por qué |
| --- | --- | --- |
| R0 × 10 | K_α baja de 173 a 71; \|u_c(0)\| de 8.65 a 3.54 V; el costo del muestreo baja (Jc emulado de +0.152 % a +0.056 %) | El control es más caro: ganancia menos agresiva y lazo más lento, que el muestreo afecta menos |
| R0 / 10 | K_α sube a 471; \|u_c(0)\| = 23.6 V, así que **satura** a 10 V; el muestreo cuesta más (+0.42 %) | Ganancia agresiva: lazo rápido, más sensible al periodo |
| Peso de α en Q0 × 10 | K_α sube a 399; \|u_c(0)\| = 19.9 V (satura) | Se castiga más la inclinación del péndulo |
| Ts = 10 ms | Ja +0.90 %; ganancia continua emulada +5.1 % | La pérdida crece con Ts; la ganancia continua emulada se degrada mucho más rápido que la DARE |
| Ts = 20 ms | Ja +3.6 %; ganancia continua emulada +35.9 % | Igual, más marcado |
| Pesos en las velocidades (Q0 + diag(0,0,1,1)) | La brecha entre (b) y (a) ya no es diminuta: crece como Ts² y no como Ts^7.8 | Con Q0·B ≠ 0 aparece el término cruzado Nd de orden Ts² |
| Cambiar la resolución del encoder | E5.1 no cambia | E5.1 usa el modelo lineal con estado exacto; el encoder solo afecta a los escenarios |
| Oscilador con Ts = π/ω | Se pierde la controlabilidad: Ad = −I y rank = 1 | Es el caso patológico de Kalman–Ho–Narendra, con autovalores ±jω |

### Deducciones que te pueden pedir (6 pts)

1. **Van Loan.** F = [A B; 0 0] y W = blkdiag(Q0, R0). La exponencial de [−F' W; 0 F]·Ts tiene bloques E12 y E22.
   E22 = e^{F·Ts} da Ad y Bd, y E22'·E12 = ∫ e^{F's} W e^{Fs} ds da Qd, Nd y Rd a la vez.
2. **Orden Ja ≤ Jb ≤ Jc.** (a) es óptimo para el costo continuo muestreado exacto, así que ninguna otra ganancia
   constante puede costar menos. (b) usa pesos aproximados (Q0·Ts, R0·Ts). (c) ni siquiera se diseñó para el sistema discreto.
3. **Por qué (b) y (a) son casi iguales.** Como Q0·B = 0, el término cruzado es pequeño: Nd = Q0·A·B·Ts³/6 + O(Ts⁴),
   y Rd − R0·Ts es de orden Ts⁵. Argumento extra (no está en el informe): el término de orden Ts² en Qd,
   (A'Q0 + Q0A)·Ts²/2, es casi una diferencia x_{k+1}'Q0x_{k+1} − x_k'Q0x_k. Sumar ese tipo de término al costo no
   cambia la política óptima, y por eso la brecha cae con pendiente ≈ 7.8.
4. **Controlabilidad bajo muestreo.** Kalman–Ho–Narendra: se pierde solo si dos autovalores distintos cumplen
   λi − λj = j·2πk/Ts. Los de A son reales (0, 9.95, −4.02 y −17.6 rad/s), así que nunca ocurre. El margen PBH crece
   con Ts (4.3×10⁻⁴ en 0.5 ms y 3.3×10⁻² en 40 ms): cuando Ts → 0, Ad → I y Bd → 0. Es mal condicionamiento, no
   pérdida de rango.
5. **Modelo de 4 estados.** Euler–Lagrange con x = [θ α θ̇ α̇]. Por perturbación singular, como τe = Lm/Rm ≪ Ts, se
   hace Lm → 0. Queda i_a = (Vm − km·θ̇)/Rm, y la fricción del brazo aumenta en kt·km/Rm.
6. **Error que cometió la IA (entrada 3 del anexo).** El par motor se sumaba dos veces y B salía el doble. Se detectó
   al comparar con `lineal_qube` del kit.

### Código y verificación (4 pts)

| Qué te pueden pedir | Dónde está |
| --- | --- |
| Van Loan | `src/van_loan_costo.m`, líneas 13–18 (`expm`, `E22'*E12`) |
| DARE con término cruzado (doblamiento) | `src/dare_sda.m`, líneas 20–28 |
| Los tres diseños y sus costos | `e5_1_muestreo.m`, líneas 21–31 |
| Contraejemplo del oscilador | `e5_1_muestreo.m`, líneas 85–90 |
| Modelo y linealización propios | `src/modelo_propio.m`, `src/lineal_propio.m` |
| Pruebas con respuesta conocida | `pruebas_conocidas.m` |

Reproducir en vivo la verificación del modelo contra el kit (entrada 5 del anexo de IA):

```matlab
config_rutas; p = parametros_qube();
[A, B] = lineal_propio(p); [Ak, Bk] = lineal_qube(p);
norm([A B] - [Ak Bk]) / norm([Ak Bk])   % debe salir del orden de 1e-12
```

## Pacheco — E5.2 retardo y escenarios C1–C4

Idea central: con una muestra de retardo, la ganancia DARE sin compensar desestabiliza el lazo para Ts > 14.60 ms
(11.60 ms si se usa la ganancia continua emulada). A 2 ms el retardo cuesta +6.40 % y el rediseño lo baja a +5.86 %.

### Predicciones ante un cambio (6 pts)

| Cambio que propone el docente | Qué pasa con Ts,c | Por qué |
| --- | --- | --- |
| R0 × 10 | Sube de 14.60 a 25.7 ms (con K0 emulada: de 11.6 a 20.5 ms) | Ganancia menos agresiva: menor ancho de banda ωc y más margen de fase para absorber el desfase ωc·Ts |
| R0 / 10 | Baja a 8.0 ms | Ganancia más agresiva: más ancho de banda y menos margen |
| Peso de α en Q0 × 10 | Baja a 8.3 ms | Lazo más rápido sobre el modo inestable |
| Peso de θ en Q0 × 10 | Baja poco: 13.0 ms | El modo del brazo es lento y casi no fija el margen |
| Pesos en las velocidades | Baja a 7.9 ms (K0 emulada: 3.8 ms) | Más ganancia en las velocidades, que es la parte más sensible al retardo |
| Dos muestras de retardo | Ts,c baja a 7.9 ms, casi la mitad | El desfase extra se duplica; el modelo aumentado tendría dos estados de memoria |
| Simular a 0.9·Ts,c y 1.1·Ts,c | Estable a 13.1 ms (ρ = 0.965) e inestable a 16.1 ms (ρ = 1.041) | Ya está hecho con el simulador no lineal del kit (Fig. 3) |
| C2 con R0 × 10 | \|u_c\| máximo baja de unos 60 a unos 25 V | Ganancia K_α de 173 a 71; con α(0) = 0.35 rad el pico es K·x0 |

### Deducciones que te pueden pedir (6 pts)

1. **Modelo aumentado.** Con retardo, la entrada aplicada en el periodo k es v_k = u_{k−1}. Con s_k = [x_k; v_k]:
   s_{k+1} = Az·s_k + Bz·u_k, con Az = [Ad Bd; 0 0] y Bz = [0; 1].
2. **Lazo sin compensar.** Con u_k = −Ka·x_k, el lazo es [Ad Bd; −Ka 0]. Ts,c es donde su radio espectral ρ llega a
   1; se busca por bisección y se confirma con `brentq` en Python.
3. **Costo con R > 0.** El costo exacto del intervalo k es s_k'·Wd·s_k con Wd = [Qd Nd; Nd' Rd]; no depende de u_k,
   así que R sería 0. Se desplaza un paso: c_k = s_{k+1}'·Wd·s_{k+1}. Eso da Qz = Az'·Wd·Az, Nz = Az'·Wd·Bz y Rz = Rd > 0.
4. **Por qué el rediseño empeora C2 un 0.6 %.** La optimalidad vale para el modelo lineal sin saturación y con
   u_{−1} = 0. C2 satura (pico de 60 V contra el límite de 10 V), así que esa garantía no aplica.
5. **Escenarios.** C1: α(0) = 0.05 rad. C2: α(0) = 0.35 rad (satura 1.9 % del tiempo). C3: impulso de 6×10⁻⁴ en
   t = 1 s. C3b: impulso de 2×10⁻³ (satura). C4: 200 plantas con mp, Lp, Rm y kt en ±20 % (200/200 éxitos). C5 no aplica a E5.

### Código y verificación (4 pts)

| Qué te pueden pedir | Dónde está |
| --- | --- |
| Modelo aumentado y costo desplazado | `src/aumentar_retardo.m`, líneas 11–14 |
| Radio espectral sin compensar | `e5_2_retardo.m`, línea 26 y función `rho_retardo` (líneas 106–108) |
| Bisección de Ts,c | `e5_2_retardo.m`, líneas 31–42 |
| Controlador con retardo en el simulador | `src/ctrl_retardo.m` y la opción `retardo = 1` de `kit/simular_qube.m` |
| Definición de los escenarios | `kit/escenario_qube.m`, líneas 10–30 |
| Corrida de C1–C4 | `escenarios.m` |

Reproducir en vivo el radio espectral en Ts,c (entrada 10 del anexo de IA):

```matlab
config_rutas; p = parametros_qube(); d = diseno_base_qube();
[A, B] = lineal_propio(p); T = 0.0146;
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, d.Q0, d.R0, T);
[~, Ka] = dare_sda(Ad, Bd, Qd, Rd, Nd);
max(abs(eig([Ad, Bd; -Ka, 0])))   % debe salir muy cerca de 1
```

## Rojas — E5.3 Hewer y Q-learning

Idea central: sin ruido, el Q-learning repite exactamente la iteración de Hewer sin conocer (Ad, Bd). Con N = 15
muestras por iteración llega a un error menor que 10⁻⁶ en 3 iteraciones, es decir, 45 muestras. Con N < 15 no puede,
porque la función Q tiene p = 15 parámetros.

### Predicciones ante un cambio (6 pts)

| Cambio que propone el docente | Qué pasa | Por qué |
| --- | --- | --- |
| R0 × 10 (K0 sigue siendo la ganancia continua base) | Hacen falta 5 iteraciones: 75 muestras | K0 queda lejos del nuevo óptimo (error inicial 158 %); la convergencia es cuadrática, pero parte de más lejos |
| Peso de α en Q0 × 10, o R0 / 10 | 4 iteraciones: 60 muestras | Error inicial de 54–61 % |
| N = 14 por iteración | No converge (error final 1.36) | 14 ecuaciones para 15 incógnitas: el sistema queda indeterminado |
| Sin exploración (σ = 0) | No converge: el rango de los regresores es 10 < 15 | Con u = −Kx, z vive en un subespacio de dimensión 4 y solo hay 4·5/2 = 10 monomios independientes |
| Exploración más grande, sin ruido | Mismas 45 muestras | Sin ruido, la ecuación de Bellman se cumple exactamente; σ solo mejora el condicionamiento |
| Una muestra de retardo | p sube a 21 (z de dimensión 6: 6·7/2) y se necesitan 63 muestras | Hay un estado más, u_{k−1} |
| Ruido de proceso y mediciones cuantizadas | Aparece sesgo: es E5.4 | Errores en las variables; mínimos cuadrados ordinarios deja de ser consistente |
| Umbral de 10⁻⁵ en vez de 10⁻⁶ | Bastan 30 muestras (2 iteraciones) | Tras 2 iteraciones el error de Hewer es 1.4×10⁻⁶ |

### Deducciones que te pueden pedir (6 pts)

1. **Función Q de una política.** Con z = [x; u], Q_K(z) = z'·H·z, con H = W + [Ad Bd]'·P_K·[Ad Bd], donde P_K es el
   costo de seguir K.
2. **Ecuación de Bellman como regresión.** z_k'·H·z_k = c_k + z̄_{k+1}'·H·z̄_{k+1}, con z̄_{k+1} = [x_{k+1}; −K·x_{k+1}].
   Con φ(z) = los monomios z_i·z_j (i ≤ j) queda [φ(z_k) − φ(z̄_{k+1})]'·θ = c_k: una ecuación lineal por muestra en
   15 incógnitas.
3. **Mejora de la política.** Minimizar z'Hz en u da K_{j+1} = Huu⁻¹·Hux. Es la misma actualización de Hewer, pero
   sin usar Ad ni Bd.
4. **Por qué converge cuadráticamente.** La iteración de política es el método de Newton aplicado a la DARE (Hewer,
   1971; Kleinman en tiempo continuo). Los errores de Kj son 5.5×10⁻², 1.6×10⁻³, 1.4×10⁻⁶ y 1.1×10⁻¹²: el exponente
   casi se duplica cada vez.
5. **Por qué una semilla da 30 y no 45 (entrada 24 del anexo).** Tras 2 iteraciones el error es 1.41×10⁻⁶, apenas
   por encima del umbral. En la semilla 107, el error numérico de los mínimos cuadrados (sistema cuadrado de 15×15)
   lo dejó por debajo. El conteo depende del umbral elegido.
6. **Condiciones de Bradtke et al. (1994).** Par controlable, K0 estabilizante y excitación persistente.

### Código y verificación (4 pts)

| Qué te pueden pedir | Dónde está |
| --- | --- |
| Base cuadrática φ(z) | `src/ql_base.m`, líneas 1–11 |
| De θ a H | `src/ql_theta2H.m` |
| Mejora K = Huu⁻¹·Hux | `src/ql_politica.m`, línea 3 |
| Evaluación por mínimos cuadrados | `src/ql_evaluar.m` (método `'ls'`) |
| Q-learning sobre el modelo lineal | `src/ql_lineal.m` |
| Iteración de Hewer | `src/dare_hewer.m`, líneas 12–18 |
| Barrido de N y las 45 muestras | `e5_3_qlearning.m`, líneas 27–38 |

Reproducir en vivo las 45 muestras (entrada 14 del anexo de IA). La versión independiente en NumPy está en
`python/verificacion_independiente.py`.

```matlab
config_rutas; p = parametros_qube(); d = diseno_base_qube();
[A, B] = lineal_qube(p);
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, d.Q0, d.R0, p.Ts);
W = [Qd, Nd; Nd', Rd]; [~, Ka] = dare_sda(Ad, Bd, Qd, Rd, Nd);
Q = ql_lineal(Ad, Bd, W, d.K0, 15, 12, 0.5, [0; 0.05; 0; 0], 21, 'ls', Ka);
[Q.muestras(:), Q.err(:)]   % el error baja de 1e-6 en 45 muestras
```

## Zárate — E5.4 datos realistas y E5.5 seguridad

Idea central: con mediciones cuantizadas y velocidades estimadas, los mínimos cuadrados ordinarios fallan (error de
113.7 %) por errores en las variables. Las variables instrumentales lo reducen (Q-IV, 11.9 %), pero la identificación
más DARE es mejor (3.8 %). La exploración cuesta ΔJ = 0.2243 en 5 s con σ = 2 V, y desplegar en línea lo aprendido
es peligroso.

### Predicciones ante un cambio (6 pts)

| Cambio que propone el docente | Qué pasa | Por qué |
| --- | --- | --- |
| σ de exploración de 2 a 4 V | ΔJ se multiplica por unas 4 (medido 0.873, fórmula 0.904); satura el 1.7 % del tiempo | ΔJ ∝ σ²; la saturación recorta la exploración y por eso el valor medido queda debajo de la fórmula |
| σ de 2 a 1 V | ΔJ baja a la cuarta parte (0.056) y el error de Q-IV sube (de 11.9 a 13.6 %) | Menos excitación: la señal pesa menos frente al ruido y la cuantización |
| Duración de 5 a 10 s | ΔJ casi se duplica | ΔJ ≈ N·σ²·(Bd'·P_K·Bd + Rd), lineal en el número de muestras |
| Encoder con el doble de resolución | Los sesgos de Q-LS y Q-IV bajan; ID se acerca a ID*. En el lazo, J de C1 baja de 0.033 a 0.031; al revés, con 1024 cuentas sube a 0.038 y con 512 a 0.059, y C1 falla por poco (\|α̇\| final 0.218 > 0.2 rad/s; en MATLAB también falla, J = 0.056) | El ruido de cuantización tiene varianza q²/12; menos error en las variables |
| Usar el estado real en vez del estimado | Q-IV* queda con sesgo de 3.0 % (en vez de 19.6 %), pero Q-LS* sigue fallando (115 %) | Con estado real queda solo el ruido de proceso: el instrumento φ(z_k) no se correlaciona con w_k, pero los mínimos cuadrados ordinarios sí |
| Más datos para Q-IV con datos estimados | El sesgo no baja (se estanca) | Es sesgo, no varianza: el filtro tiene memoria y correlaciona x̂ con el error |
| Desplegar cada política en línea con N = 500 | Viola \|θ\| ≤ π/2 en 8 de 10 corridas (Q-IV) y en 10 de 10 (Q-LS) | Una política mal estimada se aplica a la planta real antes de validarla |
| Desplegar con N = 2500 | Violaciones en 1 de 10 | Más datos por iteración dan políticas menos erráticas |

### Deducciones que te pueden pedir (6 pts)

1. **Errores en las variables.** En la regresión de Bellman el regresor es φ(z_k) − φ(z̄_{k+1}), y z̄_{k+1} contiene
   x_{k+1}, que trae el ruido de proceso w_k (y el error de estimación). Regresor y error de la ecuación quedan
   correlacionados, así que los mínimos cuadrados ordinarios son sesgados aunque haya muchos datos.
2. **Variables instrumentales (LSTD, Bradtke y Barto 1996).** Se multiplica la ecuación por un instrumento
   correlacionado con el regresor pero no con el error: φ(z_k). Queda
   θ = (Σ φ(z_k)·[φ(z_k) − φ(z̄_{k+1})]')⁻¹ · Σ φ(z_k)·c_k.
3. **Costo de la exploración.** u_k = −K·x_k + e_k, con e_k independiente y varianza σ². Cada e_k paga Rd·σ²
   directamente y Bd'·P_K·Bd·σ² por el estado que perturba después. Los términos cruzados tienen media cero. Sumando
   las N = 2499 muestras: E[ΔJ] = N·σ²·(Bd'·P_K·Bd + Rd) = 0.2260, contra 0.2243 medido (0.7 %).
4. **Por qué ID es más robusta que Q.** Estima 20 parámetros lineales, [A'; B'] = [X U] \ X⁺, en vez de una forma
   cuadrática de 15 coeficientes con productos de variables ruidosas. K_θ es la componente peor identificada porque el
   brazo es casi un integrador poco excitado y pesa poco en Q0.
5. **Comparación con la literatura.** Recht (2019): con modelo (identificar y luego diseñar) suele necesitar menos
   datos que sin modelo en el LQR. Dean et al. (2020) proponen además diseñar un controlador robusto al error del
   modelo (Coarse-ID), porque la equivalencia cierta pura puede no estabilizar con pocos datos (corregido el 15/11,
   entrada 28 del anexo).

### Código y verificación (4 pts)

| Qué te pueden pedir | Dónde está |
| --- | --- |
| Cuantización de los encoders | `kit/simular_qube.m`, línea 36; paso q en `kit/parametros_qube.m`, línea 34 |
| Variables instrumentales | `src/ql_evaluar.m` (método `'iv'`) |
| Identificación + DARE | `src/ident_dare.m`, línea 4 |
| Los 6 métodos y el Monte Carlo de 80 experimentos | `e5_4_realista.m` (caché en `cache/e5_4_lotes.mat`) |
| Fórmula del costo de exploración | `e5_5_seguridad.m`, líneas 30–34 |
| Experimento con exploración | `src/experimento_exploracion.m` |

Reproducir en vivo la fórmula del costo de exploración (entrada 17 del anexo de IA):

```matlab
config_rutas; p = parametros_qube(); d = diseno_base_qube();
[A, B] = lineal_qube(p);
[Ad, Bd, Qd, Nd, Rd] = van_loan_costo(A, B, d.Q0, d.R0, p.Ts);
K = d.K0; Acl = Ad - Bd*K;
PK = dlyap_propio(Acl, Qd - Nd*K - K'*Nd' + K'*Rd*K);
2499 * 2^2 * (Bd'*PK*Bd + Rd)   % debe dar unos 0.2260
```

## Preguntas para todos y números clave

El docente elige una segunda subsección y puede tomar cualquier paso del anexo de IA. Todos deben poder responder
esto en menos de un minuto.

### Preguntas transversales

1. **¿Qué es el costo continuo muestreado y por qué tiene término cruzado?** Es la integral del costo continuo entre
   muestras con ZOH. El estado evoluciona dentro del intervalo con u constante, así que aparece Nd entre x_k y u_k.
2. **¿Por qué Van Loan y no una regla del rectángulo?** Es exacto para cualquier Ts; el rectángulo (diseño b) es solo
   una aproximación.
3. **¿Qué diferencia hay entre Hewer y Q-learning?** Hacen la misma iteración de política. Hewer evalúa P_K con una
   ecuación de Lyapunov que usa (Ad, Bd); el Q-learning evalúa H por regresión sobre datos.
4. **¿Por qué C5 no aplica?** C5 es el swing-up desde α = π, solo para E4; un regulador lineal alrededor de α = 0 no
   puede levantar el péndulo.
5. **¿Qué hizo la IA y qué verificó el grupo?** La IA hizo prácticamente todo el encargo. Cada resultado decisivo
   tiene un segundo camino independiente (SciPy, simulación fina, kit). El registro tiene 35 entradas (16 de ellas,
   errores detectados y corregidos). Prepara una entrada de tu subsección para reproducirla.
6. **¿Por qué falló P2 y qué se aprende?** Se predijo Ts,c entre 15 y 35 ms y salió 14.60 ms. El rediseño de Ka(Ts)
   es más agresivo de lo supuesto, y se reporta como NO, sin maquillarlo.
7. **¿Por qué se reenvió el correo de predicciones el 15/11?** El del 11/11 a las 18:37 se envió por error solo a la
   cuenta del remitente. Se reenvió sin cambios al docente y está declarado en el Anexo B. Respuesta honesta y breve.

### Números clave

| Resultado | Valor |
| --- | --- |
| K_dare a 2 ms | [−11.98, 172.93, −6.18, 9.57] |
| Autovalores de A | 0, 9.95, −4.02 y −17.6 rad/s |
| Costo extra por muestrear a 2 ms (a / b / c) | +0.036 % / +0.036 % / +0.152 % |
| Ts crítico con retardo (Ka / K0 emulada) | 14.60 ms / 11.60 ms |
| Costo del retardo a 2 ms (sin compensar / rediseñado) | +6.40 % / +5.86 % |
| Muestras de Q-learning (sin ruido) | 45 (N = 15, 3 iteraciones); 63 con retardo |
| Error de K con datos realistas (Q-LS / Q-IV / ID) | 113.7 % / 11.9 % / 3.8 % |
| Sesgo con datos realistas (Q-IV / Q-IV* / ID) | 19.6 % / 3.0 % / 1.7 % |
| Costo de exploración (σ = 2 V, 5 s) | 0.2243 medido / 0.2260 fórmula |
| Violaciones al desplegar en línea (Q-IV, N = 500) | 8 de 10 |
| C4 (200 plantas en ±20 %) | 200/200 éxitos |

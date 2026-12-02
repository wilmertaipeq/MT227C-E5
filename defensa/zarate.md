# Notas de defensa — Zárate Manchay, Rosa Illari (E5.4 y E5.5)

> Borrador preparado con IA el 23/11/2026 en la PC de Zárate (anexo de IA, entradas 38–39). Lo subió Taipe el
> 1/12 porque ella no estaba disponible.
> Revisado por Zárate: [x] sí (lo comunicó Taipe el 1/12).

Todas las cifras son de `results.json` / `informe/numeros.tex` (corrida de MATLAB). Con σ_e = 2 V y N = 2499 muestras,
salvo que se diga otra cosa.

## 1. La idea en 30 segundos (para abrir la defensa)
- **E5.4:** el Q-learning de E5.3 funciona perfecto sin ruido (45 muestras), pero aquí se aprende con los datos que de
  verdad ve el controlador: ángulos cuantizados a 2π/2048, velocidades estimadas por el filtro base y ruido de par.
  Resultado: los mínimos cuadrados ordinarios fallan (113.7 % de error), las variables instrumentales dejan un sesgo
  de 19.6 % que no desaparece con más datos, y la identificación + DARE con los mismos datos queda en 1.7 %.
- **E5.5:** explorar cuesta. Con una política fija K0 y ±2 V de exploración durante 5 s, el costo extra es 0.2243,
  y la fórmula ΔJ = N σ² (B_dᵀ P_K0 B_d + R_d) predice 0.2260 (0.7 % de diferencia). Con política fija no hubo
  violaciones; desplegando en línea cada ganancia aprendida (Q-IV, N = 500) se violó |θ| ≤ π/2 en 8 de 10 corridas.
- **Conclusión:** en esta planta conviene explorar con una política fija y segura, aprender fuera de línea y, con los
  mismos datos, identificar (A, B) y resolver la DARE.

## 2. Lo que debo poder deducir en la pizarra

### 2.1 Regresión de Bellman y por qué LS es inconsistente
- Para la política K: z_kᵀ H z_k − z̄_{k+1}ᵀ H z̄_{k+1} = c_k, con z_k = [x_k; u_k], z̄_{k+1} = [x_{k+1}; −K x_{k+1}].
- Escrito lineal en θ (los 15 coeficientes de H): (φ(z_k) − φ(z̄_{k+1}))ᵀ θ = c_k.
- Con ruido: x_{k+1} = A x_k + B u_k + w_k. El regresor contiene x_{k+1} (trae w_k) y el error de la ecuación también
  depende de w_k → regresor y error correlacionados → LS sesgado aunque N → ∞ (**errores en las variables**).

### 2.2 Variables instrumentales (Q-IV)
- Multiplico por un instrumento ψ_k correlacionado con el regresor pero no con w_k: ψ_k = φ(z_k), que solo depende de
  datos hasta el instante k.
- θ̂ = (Σ ψ_k (φ_k − φ̄_{k+1})ᵀ)⁻¹ Σ ψ_k c_k  →  `src/ql_evaluar.m`, caso `'iv'` (línea `th = ((Psis'*Phis)\(Psis'*c))./s'`).
- Columna constante (`cte = true`): con ruido de proceso el costo por etapa tiene una media λ > 0; la columna la
  absorbe para que no contamine H.
- Con el **estado real** (Q-IV*) es consistente: sesgo 62.4 % → 11.5 % → 3.0 % con N = 500, 1000, 2499.
- Con **x̂** (Q-IV) no: el error de estimación x̃_k está dentro del propio instrumento y se correlaciona con x̃_{k+1}
  (el filtro tiene memoria y la cuantización es determinista) → sesgo 19.6 % que no baja con N.

### 2.3 Identificación + DARE (ID)
- x_{k+1} = A x_k + B u_k: regresión lineal de 20 parámetros, `Th = [X, U]\Xn` en `src/ident_dare.m`, y luego
  `dare_sda` con el costo (Q_d, N_d, R_d). Es equivalencia cierta: se usa el modelo estimado como si fuera el real.
- Por qué es mejor: estima un modelo lineal en los datos, no una forma cuadrática (los regresores al cuadrado
  amplifican el ruido). Sin ruido, 5 muestras (n + m) bastan (error 2×10⁻¹¹), frente a 45 del Q-learning.

### 2.4 Costo de la exploración (E5.5)
- u_k = −K0 x_k + e_k, e_k ~ N(0, σ²). Por linealidad, x = x⁰ + xᵉ, con xᵉ_{k+1} = A_K xᵉ_k + B_d e_k.
- El término cruzado entre x⁰ y xᵉ tiene media cero (e_k es independiente de lo anterior).
- Cada e_k aporta σ² (B_dᵀ P_K0 B_d + R_d): R_d por aplicarlo y B_dᵀ P_K0 B_d por el costo futuro del estado que
  desvía (P_K0 de la Lyapunov discreta de A_K0). Con N muestras: **ΔJ = N σ² (B_dᵀ P_K0 B_d + R_d)**.
- Código: `e5_5_seguridad.m`, línea `R.dJ_teorico = Nmuestras*sigs.^2*(Bd'*PK0*Bd + Rd);`.
- Con 4 V la fórmula sobreestima (0.904 teórico frente a 0.873): 1.72 % de los periodos saturan y la exploración
  real es menor que la pedida.

## 3. Números que me pueden preguntar

| σ_e [V] | Q-LS | Q-IV | Q-IV* | ID | ID* |
|---|---|---|---|---|---|
| 0.5 | 117.4 (20) | 26.4 (5) | 16.1 (2) | 11.3 (0) | 4.8 (0) |
| 1 | 111.9 (20) | 13.6 (4) | 12.3 (4) | 6.8 (0) | 2.9 (0) |
| 2 | 113.7 (20) | 11.9 (4) | 6.2 (1) | 3.8 (0) | 1.8 (0) |
| 4 | 119.6 (20) | 8.7 (2) | 5.0 (2) | 2.1 (0) | 0.9 (0) |

Error relativo mediano de K en % (entre paréntesis: ganancias inestables de 20), N = 2499.
- Sesgo (error de la media de K): Q-IV 19.6 %, Q-IV* 3.0 %, ID 1.7 %, ID* 0.8 %.
- La componente peor estimada por Q-IV es K_θ (sesgo de 88 %): el modo del brazo es casi un integrador, poco
  excitado y poco pesado en Q₀; por eso mismo afecta poco al costo.
- Sumando las 80 experiencias (4 σ × 20 semillas): Q-IV da 15 ganancias inestables, ID 0.
- Aprendizaje en línea (10 corridas cada uno): Q-LS N = 500 → 10/10 violan; Q-IV N = 500 → 8/10; Q-IV N = 2500 → 1/10.
- Experimento seguro con K0: |θ| máximo 0.064 rad incluso con 4 V; 0 violaciones.

## 4. Predice antes de correr (preguntas tipo "cambio de parámetro")

| Si el profesor… | Mi predicción y por qué | Cómo lo compruebo |
|---|---|---|
| Duplica σ_e (1 → 2 V) | ΔJ × 4 (∝ σ²), mientras no sature | `verificar_zarate` parte 1; 0.0565 → 0.2260 |
| Duplica la duración (5 → 10 s) | ΔJ × 2 (∝ N) | cambiar `T` en `experimento_exploracion` |
| Sube σ_e en Q-IV | El error baja (más excitación frente al ruido fijo de cuantización): 26.4 % → 8.7 % de 0.5 a 4 V | tabla de arriba |
| Usa el estado real en vez de x̂ | Q-IV pasa a ser consistente (3.0 %); Q-LS sigue fallando (115 %) | métodos con * en `e5_4_realista.m` |
| Quita la exploración (σ = 0) | Rango 10 < 15: no hay excitación persistente; no se puede aprender | `ql_lineal` con `sig = 0` |
| Más datos (N = 500 → 2499) con x̂ | Q-IV casi no mejora (sesgo, no varianza); ID sí mejora | `Ns` en `e5_4_realista.m` |

## 5. Mis fuentes (qué dicen de verdad)
- **bradtke1996** (Bradtke y Barto, *Machine Learning*, 1996): LSTD para la **función de valor V** de una política
  fija en cadenas de Markov. Secciones 5.1–5.2: el ruido en las entradas sesga LS (errores en las variables) y se usa
  una variable instrumental (el vector de características actual). Convergencia con probabilidad 1. **No** trata la
  función Q: aplicarlo a Q (LSTD-Q) es posterior. El informe ya lo dice así (corregido el 23/11, subido el 1/12).
  PDF abierto: https://all.cs.umass.edu/pubs/1995_96/bradtke_b_ML96.pdf
- **recht2019** (Recht, *Annu. Rev. Control Robot. Auton. Syst.*, 2019): caso de estudio del LQR con dinámica
  desconocida; los métodos con modelo necesitan muchas menos muestras que los sin modelo (secciones 4.2 y 5), y el
  control nominal a veces no estabiliza el sistema real. arXiv: https://arxiv.org/abs/1806.09460
- **dean2020** (Dean et al., *Found. Comput. Math.*, 2020): Coarse-ID = identificar por mínimos cuadrados, acotar el
  error del modelo y diseñar un controlador robusto a ese error (System Level Synthesis). Experimentalmente estabiliza
  donde los esquemas que ignoran la incertidumbre fallan. Nosotros usamos equivalencia cierta pura, y el informe lo
  dice. arXiv: https://arxiv.org/abs/1710.01688

## 6. Lo que hice yo (para mi línea del anexo de IA)
- [x] Leí las tres fuentes (resumen + secciones indicadas). El `respaldo` = True lo marcó Taipe por mí el 1/12.
- [x] Corrí `verificar_zarate` en MATLAB (23/11; salida en `defensa/salida_verificar_zarate_MATLAB.txt`).
- [ ] Practiqué las preguntas D1–D11 del banco y las de la tabla del punto 4.
- [ ] Otro: …

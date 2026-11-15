# Lectura de fuentes ("respaldo revisado")

La guía resta 1 punto por cada cita que no exista **o que no diga lo que se le atribuye** (máximo −4).
Crossref ya confirmó que los 12 DOI existen. Falta que alguien del grupo lea cada fuente y confirme que
respalda la frase del informe. Basta con el resumen (abstract) y la sección indicada: unos 10 minutos por fuente.

| Integrante | Referencia | Qué afirmamos en el informe | Qué buscar al leer | Acceso |
|---|---|---|---|---|
| Taipe | cazzolato2011 | Ecuaciones de Euler–Lagrange del péndulo de Furuta | La deducción de las ecuaciones de movimiento y la matriz de masa | Acceso abierto (Hindawi) |
| Taipe | vanloan1978 | Fórmula de bloques para integrales con la exponencial matricial (Qd, Nd, Rd) | El teorema de la exponencial de una matriz triangular por bloques | IEEE Xplore / biblioteca UNI |
| Taipe | linxu2006 | Convergencia del algoritmo de doblamiento (SDA) para la DARE | Que el resumen afirme convergencia cuadrática del SDA | SIAM / biblioteca UNI |
| Taipe | kalman1963 | Pérdida de controlabilidad por muestreo patológico | La condición sobre autovalores con igual parte real (sin DOI: libro de actas) | Biblioteca; también la cita Åström y Wittenmark |
| Pacheco | astrom1997 | Control por computador: LQ muestreado y retardo de cómputo | Los capítulos de LQ discreto y de retardo de cómputo | Libro (biblioteca UNI) |
| Pacheco | quanser2016 | Parámetros de la planta (tabla 2.2 de la guía) | Que los valores coincidan con la tabla del manual | Manual de Quanser |
| Pacheco | kiumarsi2018 | Panorama de aprendizaje por refuerzo para control óptimo | El resumen y la sección de LQR discreto | IEEE Xplore |
| Pacheco | vrabie2009 | Iteración de política sin conocer A en tiempo continuo | El resumen: iteración de política sin conocer A | ScienceDirect |
| Rojas | hewer1971 | Iteración de política con modelo para la DARE, convergencia | El algoritmo iterativo y su resultado de convergencia (artículo de 3 páginas) | IEEE Xplore |
| Rojas | kleinman1968 | Análogo continuo (Newton–Kleinman) | La iteración con ecuaciones de Lyapunov (artículo de 2 páginas) | IEEE Xplore |
| Rojas | bradtke1994 | Q-learning cuadrático para LQR; convergencia con excitación persistente | El resumen: Q-learning, controlabilidad, excitación persistente | IEEE Xplore |
| Rojas | lewis2009 | Q-learning para el LQR discreto (programación dinámica adaptativa) | La sección de Q-learning para sistemas lineales discretos | IEEE Xplore |
| Zárate | bradtke1996 | LSTD: mínimos cuadrados para TD con variables instrumentales | El algoritmo LSTD y su relación con variables instrumentales | Springer / biblioteca |
| Zárate | recht2019 | Comparación con modelo frente a sin modelo en el LQR | El caso de estudio de LQR | También en arXiv |
| Zárate | dean2020 | Identificación por mínimos cuadrados + diseño robusto al error del modelo (Coarse-ID); cotas del número de muestras; la equivalencia cierta pura puede no estabilizar con pocos datos | El resumen, la sección 1 y los experimentos (comparación con el diseño nominal) | También en arXiv (1710.01688) |

## Cómo registrarlo
1. Lee la fuente. Si respalda la frase, abre `python/verificar_referencias.py` y cambia el último valor de esa referencia
   de `False` a `True` (lista `REFS`).
2. Si **no** la respalda, no la marques: avísale a la IA para cambiar la frase o la cita.
3. Al final corre `system('py -I python/verificar_referencias.py')` en MATLAB y avisa para recompilar el informe.

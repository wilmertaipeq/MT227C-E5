"""Deducción simbólica del modelo del péndulo de Furuta (QUBE-Servo 2) por Euler-Lagrange.

Camino independiente del kit: parte de la geometría, construye la energía cinética de la
varilla del péndulo por integración sobre su longitud, aplica Euler-Lagrange con disipación
de Rayleigh y la dinámica de armadura, y linealiza en el equilibrio superior (alpha = 0).

Salida: imprime M(alpha), los términos no lineales, (A, B) de 4 estados, (A5, B5) de 5 estados
y escribe datos/modelo_simbolico.json con los valores numéricos nominales para compararlos
con el modelo del kit (modelo_verificacion.m).

Uso:  python3 -I python/deduccion_modelo.py   (desde la raíz del repositorio)
"""
import json
import os
import sympy as sp

t = sp.symbols('t')
s = sp.symbols('s', real=True)                       # coordenada a lo largo del péndulo
mr, r, mp, Lp, Jm, Jh, g = sp.symbols('m_r r m_p L_p J_m J_h g', positive=True)
Dr, Dp, Rm, Lm, kt, km = sp.symbols('D_r D_p R_m L_m k_t k_m', positive=True)
Vm, sigma = sp.symbols('V_m sigma', real=True)       # sigma = +-1: sentido del eje de alpha
th = sp.Function('theta')(t)
al = sp.Function('alpha')(t)
ia = sp.Function('i_a')(t)

# ---------------- Geometría ----------------
er = sp.Matrix([sp.cos(th), sp.sin(th), 0])          # dirección del brazo
et = sp.Matrix([-sp.sin(th), sp.cos(th), 0])         # tangente al giro del brazo
ez = sp.Matrix([0, 0, 1])
p_s = r*er + s*(sigma*sp.sin(al)*et + sp.cos(al)*ez)  # punto del péndulo a distancia s del pivote
v_s = p_s.diff(t)

# ---------------- Energías ----------------
lam = mp/Lp                                          # densidad lineal (varilla uniforme)
Tp = sp.integrate(sp.Rational(1, 2)*lam*(v_s.dot(v_s)), (s, 0, Lp))
Jr = Jm + Jh + mr*r**2/3                             # brazo + rotor + cubo respecto del pivote
Tr = sp.Rational(1, 2)*Jr*th.diff(t)**2
Vp = sp.integrate(lam*g*p_s[2], (s, 0, Lp))          # energía potencial (alpha = 0 arriba)
Lag = sp.simplify(Tr + Tp - Vp)

# Disipación de Rayleigh y par motor
Fdis = sp.Rational(1, 2)*Dr*th.diff(t)**2 + sp.Rational(1, 2)*Dp*al.diff(t)**2
tau_m = kt*ia

q = [th, al]
# Euler-Lagrange: d/dt(dL/dqd) - dL/dq + dF/dqd = Q, con Q = [kt*ia, 0].
# eqs guarda el lado izquierdo; la fuerza generalizada se agrega al resolver.
eqs = []
for qi in q:
    e = sp.diff(Lag.diff(qi.diff(t)), t) - Lag.diff(qi) + Fdis.diff(qi.diff(t))
    eqs.append(sp.simplify(sp.expand(e)))

# Forma M(q) qdd + h(q, qd) = Q
dd = [th.diff(t, 2), al.diff(t, 2)]
M = sp.Matrix(2, 2, lambda i, j: sp.simplify(sp.expand(eqs[i]).coeff(dd[j])))
h = sp.Matrix([sp.simplify(eqs[i] - sum(M[i, j]*dd[j] for j in range(2))) for i in range(2)])

# Armadura: Lm di/dt = Vm - Rm i - km dtheta
di = (Vm - Rm*ia - km*th.diff(t))/Lm

# ---------------- Variables de estado ----------------
x1, x2, x3, x4, x5, u = sp.symbols('x1 x2 x3 x4 x5 u', real=True)
sub = {th.diff(t): x3, al.diff(t): x4, th: x1, al: x2, ia: x5, Vm: u}
# la sustitución de derivadas debe ir antes que la de las funciones
def subs_estado(expr):
    expr = expr.subs({th.diff(t): x3, al.diff(t): x4})
    return expr.subs({th: x1, al: x2, ia: x5, Vm: u})

Ms = subs_estado(M)
hs = subs_estado(h)
acc5 = Ms.LUsolve(sp.Matrix([kt*x5, 0]) - hs)
f5 = sp.Matrix([x3, x4, acc5[0], acc5[1], subs_estado(di)])

# Reducción a 4 estados (Lm -> 0): i = (u - km x3)/Rm
i_qs = (u - km*x3)/Rm
acc4 = Ms.LUsolve(sp.Matrix([kt*i_qs, 0]) - hs.subs(x5, i_qs))
f4 = sp.Matrix([x3, x4, acc4[0], acc4[1]])

X4 = sp.Matrix([x1, x2, x3, x4])
X5 = sp.Matrix([x1, x2, x3, x4, x5])
eq0 = {x1: 0, x2: 0, x3: 0, x4: 0, x5: 0, u: 0}
A4 = sp.simplify(f4.jacobian(X4).subs(eq0))
B4 = sp.simplify(f4.jacobian(sp.Matrix([u])).subs(eq0))
A5 = sp.simplify(f5.jacobian(X5).subs(eq0))
B5 = sp.simplify(f5.jacobian(sp.Matrix([u])).subs(eq0))

# ---------------- Valores nominales (tabla 2.2 de la guía) ----------------
nom = {mr: 0.095, r: 0.085, mp: 0.024, Lp: 0.129, Jm: 4.0e-6, Jh: 0.6e-6, g: 9.81,
       Dr: 0.0015, Dp: 0.0005, Rm: 8.4, Lm: 1.16e-3, kt: 0.042, km: 0.042}

def num(Mat, sg):
    return [[float(sp.N(e.subs(nom).subs(sigma, sg))) for e in Mat.row(i)] for i in range(Mat.rows)]

# Regla de signos: con Vm > 0 desde el equilibrio superior, ddtheta > 0 y ddalpha > 0
elegido = None
for sg in (1, -1):
    b = num(B4, sg)
    print(f'sigma = {sg:+d}:  B3 = {b[2][0]:+.4f},  B4 = {b[3][0]:+.4f}')
    if b[2][0] > 0 and b[3][0] > 0:
        elegido = sg
print('Sentido de alpha que cumple la regla de signos: sigma =', elegido)

pr = lambda nombre, e: print(f'\n{nombre} =\n', sp.pretty(sp.simplify(e.subs(sigma, elegido)), use_unicode=False))
pr('M(alpha)', Ms)
pr('h(x)  [Coriolis, centrífugos, gravedad, fricción]', hs)
pr('A (4 estados)', A4)
pr('B (4 estados)', B4)

res = {'sigma': elegido,
       'M_simbolica': [[str(sp.simplify(e.subs(sigma, elegido))) for e in Ms.row(i)] for i in range(2)],
       'h_simbolica': [str(sp.simplify(e.subs(sigma, elegido))) for e in hs],
       'A': num(A4, elegido), 'B': num(B4, elegido),
       'A5': num(A5, elegido), 'B5': num(B5, elegido)}
os.makedirs('datos', exist_ok=True)
with open(os.path.join('datos', 'modelo_simbolico.json'), 'w', encoding='utf-8') as f:
    json.dump(res, f, indent=1)
print('\nEscrito datos/modelo_simbolico.json')

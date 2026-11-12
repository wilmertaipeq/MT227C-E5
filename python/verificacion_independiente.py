"""Verificación independiente (segundo camino) de los resultados decisivos del encargo E5.

Recalcula con SciPy (código y bibliotecas distintos de los usados en MATLAB/Octave):
  - modelo lineal desde la deducción simbólica (datos/modelo_simbolico.json);
  - Van Loan con scipy.linalg.expm y con cuadratura numérica (scipy.integrate.quad_vec);
  - K de la DARE con término cruzado (scipy.linalg.solve_discrete_are, argumento s);
  - costos (a), (b), (c) de E5.1 en varios Ts (Lyapunov de SciPy);
  - periodo crítico con retardo por brentq y ganancia del diseño aumentado;
  - costo esperado de la exploración (fórmula cerrada) y Q-learning sin ruido en NumPy.
Compara con datos/*.json y results.json y escribe datos/verificacion_python.json.
Uso: python3 -I python/verificacion_independiente.py  (desde la raíz del repositorio)
"""
import json
import os
import numpy as np
from scipy.linalg import expm, solve_discrete_are, solve_continuous_are, solve_discrete_lyapunov
from scipy.integrate import quad_vec
from scipy.optimize import brentq

D = 'datos'
cargar = lambda n: json.load(open(os.path.join(D, n), encoding='utf-8'))
res = json.load(open('results.json', encoding='utf-8'))
e1, e2, e3, e5 = cargar('e5_1.json'), cargar('e5_2.json'), cargar('e5_3.json'), cargar('e5_5.json')
sim = cargar('modelo_simbolico.json')
A = np.array(sim['A']); B = np.array(sim['B']).reshape(4, 1)
Q0 = np.diag([1/(np.pi/4)**2, 1/(np.pi/36)**2, 0, 0]); R0 = np.array([[1/10**2]])
x0 = np.array([0, 0.05, 0, 0.0]); X0 = np.outer(x0, x0)
out = {}
sc = lambda v: np.asarray(v, float).item()   # escalar desde arreglos 1x1 (NumPy 2)
rel = lambda a, b: float(np.linalg.norm(np.asarray(a, float) - np.asarray(b, float))/np.linalg.norm(np.asarray(b, float)))


def van_loan(Ts):
    F = np.zeros((5, 5)); F[:4, :4] = A; F[:4, 4:] = B
    W = np.zeros((5, 5)); W[:4, :4] = Q0; W[4:, 4:] = R0
    E = expm(np.block([[-F.T, W], [np.zeros((5, 5)), F]])*Ts)
    Wd = E[5:, 5:].T @ E[:5, 5:]; Wd = (Wd + Wd.T)/2
    Ad = E[5:, 5:][:4, :4]; Bd = E[5:, 5:][:4, 4:]
    return Ad, Bd, Wd[:4, :4], Wd[:4, 4:], Wd[4:, 4:], F, W


def dare(Ad, Bd, Q, R, N=None):
    if N is None: N = np.zeros_like(Bd)
    P = solve_discrete_are(Ad, Bd, Q, R, s=N)
    K = np.linalg.solve(R + Bd.T @ P @ Bd, Bd.T @ P @ Ad + N.T)
    return P, K


def costo(Acl, W, X):
    if max(abs(np.linalg.eigvals(Acl))) >= 1: return np.inf
    P = solve_discrete_lyapunov(Acl.T, W)
    return float(np.trace(P @ X))


# 1) modelo frente a results.json
out['modelo_A_vs_results'] = rel(A, res['A']); out['modelo_B_vs_results'] = rel(B, np.array(res['B']).reshape(4, 1))
# 2) Van Loan: expm frente a cuadratura
Ad, Bd, Qd, Nd, Rd, F, W = van_loan(2e-3)
I, _ = quad_vec(lambda s: expm(F.T*s) @ W @ expm(F*s), 0, 2e-3, epsabs=1e-16, epsrel=1e-13)
out['van_loan_vs_cuadratura'] = rel(np.block([[Qd, Nd], [Nd.T, Rd]]), I)
# 3) K de la DARE (2 ms) frente a results.json
P, K = dare(Ad, Bd, Qd, Rd, Nd)
out['K_dare_scipy'] = K.ravel().tolist()
out['K_dare_vs_results'] = rel(K.ravel(), np.array(res['K_dare']).ravel())
Pc = solve_continuous_are(A, B, Q0, R0); Jc = float(x0 @ Pc @ x0)
out['J_continuo_vs_matlab'] = abs(Jc - e1['Jcont'])/Jc
# 4) costos de E5.1 en varios Ts
K0 = np.array(res['K0']).reshape(1, 4)
Ts_all = np.array(e1['Ts']); difs = []
for i in [0, 10, 20, 30, 40, 50, len(Ts_all) - 1]:
    T = Ts_all[i]; Ad, Bd, Qd, Nd, Rd, _, _ = van_loan(T)
    Wk = lambda K: Qd - Nd @ K - K.T @ Nd.T + K.T @ Rd @ K
    _, Ka = dare(Ad, Bd, Qd, Rd, Nd); _, Kb = dare(Ad, Bd, Q0*T, R0*T)
    J = [costo(Ad - Bd @ Ka, Wk(Ka), X0), costo(Ad - Bd @ Kb, Wk(Kb), X0), costo(Ad - Bd @ K0, Wk(K0), X0)]
    Jm = [e1['Ja'][i], e1['Jb'][i], e1['Jc_em'][i]]
    for a, b in zip(J, Jm):
        if np.isfinite(a) and b is not None: difs.append(abs(a - b)/a)
        elif not np.isfinite(a) and b is None: difs.append(0.0)
        else: difs.append(np.inf)
out['E5_1_costos_dif_max'] = float(max(difs))
# 5) periodo crítico con retardo y diseño aumentado
def rho_unc(T):
    Ad, Bd, Qd, Nd, Rd, _, _ = van_loan(T); _, Ka = dare(Ad, Bd, Qd, Rd, Nd)
    return max(abs(np.linalg.eigvals(np.block([[Ad, Bd], [-Ka, np.zeros((1, 1))]])))) - 1
Tc = brentq(rho_unc, 5e-3, 30e-3, xtol=1e-14)
out['Ts_critico_scipy'] = Tc
out['Ts_critico_dif'] = abs(Tc - res['Ts_critico_retardo'])/Tc
Ad, Bd, Qd, Nd, Rd, _, _ = van_loan(2e-3)
Az = np.block([[Ad, Bd], [np.zeros((1, 5))]]); Bz = np.vstack([np.zeros((4, 1)), [[1.0]]])
Wd = np.block([[Qd, Nd], [Nd.T, Rd]])
Pz, Kz = dare(Az, Bz, Az.T @ Wd @ Az, Bz.T @ Wd @ Bz, Az.T @ Wd @ Bz)
out['Kz_vs_matlab'] = rel(Kz.ravel(), np.array(e2['Ts2']['Kz']).ravel())
# costo del rediseño por simulación directa (camino distinto de la DARE)
s = np.concatenate([x0, [0.0]]); J = 0.0
for k in range(20000):
    J += s @ Wd @ s; s = (Az - Bz @ Kz) @ s
out['J_redisenado_sim_vs_matlab'] = abs(J - e2['Ts2']['J_aug'])/J
# 6) costo esperado de la exploración: N sig^2 (Bd' P_K0 Bd + Rd)
Acl = Ad - Bd @ K0
PK0 = solve_discrete_lyapunov(Acl.T, Qd - Nd @ K0 - K0.T @ Nd.T + K0.T @ Rd @ K0)
dJ = 2499*4*(sc(Bd.T @ PK0 @ Bd) + sc(Rd))
out['dJ_teorico_scipy'] = dJ
out['dJ_teorico_dif'] = abs(dJ - res['e5_detalle']['costo_exploracion_teorico'])/dJ
out['dJ_simulado_vs_teorico'] = abs(res['costo_exploracion'] - dJ)/dJ
# 7) Q-learning sin ruido, implementación NumPy independiente (p = 15)
rng = np.random.default_rng(7)
Wfull = np.block([[Qd, Nd], [Nd.T, Rd]])
iu = np.triu_indices(5)
phi = lambda z: np.outer(z, z)[iu]
Kq = K0.copy(); x = x0.copy(); errs = []; muestras = 0
for j in range(8):
    Phi, c = [], []
    for k in range(15):
        u = sc(-Kq @ x) + 0.5*rng.standard_normal()
        z = np.append(x, u); xn = Ad @ x + Bd.ravel()*u
        zn = np.append(xn, sc(-Kq @ xn))
        Phi.append(phi(z) - phi(zn)); c.append(z @ Wfull @ z); x = xn
    th = np.linalg.lstsq(np.array(Phi), np.array(c), rcond=None)[0]
    H = np.zeros((5, 5)); H[iu] = th; H = (H + H.T)/2
    Kq = (H[4:, :4]/H[4, 4]); muestras += 15
    errs.append(rel(Kq.ravel(), K.ravel()))
out['qlearning_numpy_err'] = errs
out['qlearning_numpy_muestras_1e-6'] = 15*(next(i for i, e in enumerate(errs) if e < 1e-6) + 1)
# 8) pruebas conocidas escalares
P1, K1 = dare(np.array([[1.5]]), np.array([[1.0]]), np.eye(1), np.eye(1))
out['escalar_P_K'] = [sc(P1), sc(K1)]
out['escalar_rho_retardo'] = float(max(abs(np.linalg.eigvals([[1.5, 1], [-sc(K1), 0]]))))
Pz1, _ = dare(np.array([[1.5, 1], [0, 0]]), np.array([[0], [1.0]]), np.diag([1.0, 0]), np.eye(1))
out['escalar_costo_aumentado'] = float(Pz1[0, 0])

json.dump(out, open(os.path.join(D, 'verificacion_python.json'), 'w', encoding='utf-8'), indent=1)
print('--- Verificación independiente (SciPy) ---')
for k, v in out.items():
    print(f'{k:34s} {v}')

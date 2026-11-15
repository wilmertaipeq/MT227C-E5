"""Verificación de referencias contra Crossref (sección 4.4 de la guía).

Estados por referencia con DOI:
  1. resuelve            : el DOI existe en Crossref.
  2. metadatos coinciden : título, primer autor y año coinciden con los citados.
  3. respaldo revisado   : lo confirma el grupo leyendo la fuente (campo 'respaldo' abajo).
Un fallo de red se registra como "no verificado (fallo de red)", no como cita falsa.
Las referencias sin DOI (manuales, libros) se listan con su registro estable.
Si no hay red para NINGUNA referencia, no se sobrescribe la salida anterior (se avisa y se conserva).
Uso: python3 -I python/verificar_referencias.py  -> datos/verificacion_referencias.txt
"""
import datetime
import json
import os
import re
import unicodedata
import urllib.request

REFS = [
    # clave, DOI, título esperado (inicio), primer autor, año, afirmación que respalda, respaldo revisado por el grupo
    ('cazzolato2011', '10.1155/2011/528341', 'On the Dynamics of the Furuta Pendulum', 'Cazzolato', 2011,
     'ecuaciones de Euler-Lagrange del péndulo de Furuta', False),
    ('vanloan1978', '10.1109/TAC.1978.1101743', 'Computing integrals involving the matrix exponential', 'Van Loan', 1978,
     'fórmula de bloques para Qd, Nd, Rd', False),
    ('hewer1971', '10.1109/TAC.1971.1099755', 'An iterative technique for the computation of the steady state gains',
     'Hewer', 1971, 'iteración de política con modelo, convergencia cuadrática', False),
    ('kleinman1968', '10.1109/TAC.1968.1098829', 'On an iterative technique for Riccati equation computations',
     'Kleinman', 1968, 'análogo continuo (Newton-Kleinman)', False),
    ('linxu2006', '10.1137/040617650', 'Convergence Analysis of Structure-Preserving Doubling Algorithms', 'Lin', 2006,
     'convergencia del algoritmo de doblamiento para la DARE', False),
    ('bradtke1994', '10.1109/ACC.1994.735224', 'Adaptive linear quadratic control using policy iteration', 'Bradtke', 1994,
     'Q-learning cuadrático, excitación persistente, convergencia', False),
    ('bradtke1996', '10.1007/BF00114723', 'Linear Least-Squares algorithms for temporal difference learning', 'Bradtke', 1996,
     'LSTD: mínimos cuadrados con variables instrumentales', False),
    ('lewis2009', '10.1109/MCAS.2009.933854', 'Reinforcement learning and adaptive dynamic programming for feedback control',
     'Lewis', 2009, 'Q-learning para LQR discreto (ADP)', False),
    ('vrabie2009', '10.1016/j.automatica.2008.08.017', 'Adaptive optimal control for continuous-time linear systems',
     'Vrabie', 2009, 'iteración de política sin modelo en tiempo continuo', False),
    ('kiumarsi2018', '10.1109/TNNLS.2017.2773458', 'Optimal and Autonomous Control Using Reinforcement Learning',
     'Kiumarsi', 2018, 'panorama de RL para control óptimo', False),
    ('recht2019', '10.1146/annurev-control-053018-023825', 'A Tour of Reinforcement Learning', 'Recht', 2019,
     'comparación con modelo frente a sin modelo en LQR', False),
    ('dean2020', '10.1007/s10208-019-09426-y', 'On the Sample Complexity of the Linear Quadratic Regulator', 'Dean', 2020,
     'identificación por mínimos cuadrados + diseño robusto (Coarse-ID); cotas de muestras', False),
]
SIN_DOI = [
    ('quanser2016', 'Quanser Inc., QUBE-Servo 2 User Manual, 2016 (tabla 2.2 de parámetros).'),
    ('kalman1963', 'Kalman, Ho, Narendra, Controllability of linear dynamical systems,\n'
                   '               Contributions to Differential Equations, 1, pp. 189-213, 1963.'),
    ('astrom1997', 'Åström, Wittenmark, Computer-Controlled Systems, 3.a ed., Prentice Hall, 1997.'),
]


def norm(s):
    s = unicodedata.normalize('NFKD', s).encode('ascii', 'ignore').decode().lower()
    return re.sub(r'[^a-z0-9 ]', '', s)


def consultar(doi):
    req = urllib.request.Request('https://api.crossref.org/works/' + doi,
                                 headers={'User-Agent': 'MT227C-verificador/1.0'})
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.load(r)['message']


lineas = ['Verificación de referencias contra Crossref (consulta: %s)' % datetime.date.today().isoformat(), '=' * 60]
fallos_red = 0
for clave, doi, tit, autor, anio, afirm, resp in REFS:
    try:
        m = consultar(doi)
        t = (m.get('title') or [''])[0]
        a = (m.get('author') or [{}])[0].get('family', '')
        y = (m.get('issued', {}).get('date-parts') or [[None]])[0][0]
        anio_ok = (y is None) or abs(y - anio) <= 1           # algunas actas no registran el año en Crossref
        coincide = norm(tit)[:30] in norm(t) and norm(autor) in norm(a) and anio_ok
        estado = 'resuelve; ' + ('metadatos coinciden' if coincide else 'METADATOS NO COINCIDEN (%s / %s / %s)' % (t, a, y))
        if coincide and y is None:
            estado += ' (año no registrado en Crossref)'
    except Exception as e:  # sin red o DOI inexistente
        msg = str(e)
        if '404' in msg:
            estado = 'NO RESUELVE (404)'
        else:
            estado = 'no verificado (fallo de red)'
            fallos_red += 1
    lineas.append('%-13s %-36s %s' % (clave, doi, estado))
    lineas.append('%13s respalda: %s' % ('', afirm))
    lineas.append('%13s respaldo: %s' % ('', 'revisado' if resp else 'pendiente (lectura del grupo)'))
lineas.append('-' * 60)
lineas.append('Referencias sin DOI (registro estable):')
for clave, txt in SIN_DOI:
    lineas.append('%-14s %s' % (clave, txt))
os.makedirs('datos', exist_ok=True)
salida = os.path.join('datos', 'verificacion_referencias.txt')
if fallos_red == len(REFS) and os.path.exists(salida):
    print('AVISO: sin conexión a Crossref; se conserva la verificación anterior en ' + salida)
    print('       Vuelve a correr este script con internet antes de compilar el informe.')
    raise SystemExit(0)
open(os.path.join('datos', 'verificacion_referencias.txt'), 'w', encoding='utf-8').write('\n'.join(lineas) + '\n')
print('\n'.join(lineas))

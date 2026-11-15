"""Genera informe/numeros.tex: macros LaTeX con TODOS los números citados en el informe,
leídos de results.json y datos/*.json regenerados por run_all. Así ningún número del
informe se escribe a mano (regla: número del informe = results.json).
Uso: python3 -I python/macros_informe.py  (desde la raíz del repositorio)
"""
import json
import os
import numpy as np

R = json.load(open('results.json', encoding='utf-8'))
ld = lambda n: json.load(open(os.path.join('datos', n), encoding='utf-8'))
M, T = ld('modelo.json'), ld('pruebas_conocidas.json')
e1, e2, e3, e4, e5 = ld('e5_1.json'), ld('e5_2.json'), ld('e5_3.json'), ld('e5_4.json'), ld('e5_5.json')
VP = ld('verificacion_python.json')
out = []


def sci(x, d=1):
    """Notación científica para LaTeX."""
    if x is None: return r'\text{---}'
    if abs(x) < 1e-15: return r'<10^{-15}'
    e = int(np.floor(np.log10(abs(x)))); m = x/10**e
    return r'%.*f\times10^{%d}' % (d, m, e)


def mac(nombre, valor):
    out.append(r'\newcommand{\%s}{%s}' % (nombre, valor))


f = lambda x, d=4: ('%.*f' % (d, x)) if x is not None else r'\text{---}'
pct = lambda x, d=2: '%.*f' % (d, 100*x)
vec = lambda v, d=3: r'[\,' + r',\ '.join('%.*f' % (d, a) for a in np.ravel(np.array(v, float))) + r'\,]'

# ---------- modelo ----------
mac('errKitA', sci(M['err_kit']['A'])); mac('errJacA', sci(M['err_jac']['A'])); mac('errJacB', sci(max(M['err_jac']['B'], 1e-17)))
mac('errJacKitA', sci(M['err_jac']['A_kit'])); mac('errSimbA', sci(M['err_simb']['A']))
mac('errNoLineal', sci(M['err_nolineal'])); mac('errKitAcinco', sci(max(M['err_kit']['A5'], 1e-18)))
mac('BtresV', f(M['B3'])); mac('BcuatroV', f(M['B4']))
mac('poloElec', '%.1f' % M['polo_electrico']); mac('tauElec', '%.3f' % (1e3*M['tau_electrica']))
mac('difPolosMec', sci(M['dif_polos_mecanicos']))
ea = sorted(M['eig_A']); mac('eigA', r',\ '.join('%.3f' % x for x in ea))
mac('Bvec', vec(R['B'], 3)); mac('Kcero', vec(R['K0'], 3))
mac('Afila', vec(np.array(R['A'])[2], 3)); mac('Afilacuatro', vec(np.array(R['A'])[3], 3))
# ---------- pruebas conocidas ----------
for i, t in enumerate(T):
    mac('PCobt' + 'abcdefghij'[i], '%.6f' % t['obtenido']); mac('PCerr' + 'abcdefghij'[i], sci(t['error']))
mac('PCok', '%d de %d' % (sum(t['ok'] for t in T), len(T)))
# ---------- E5.1 ----------
mac('Jcont', '%.6f' % e1['Jcont'])
mac('Jados', '%.6f' % e1['Ts2']['Ja']); mac('Jbdos', '%.6f' % e1['Ts2']['Jb']); mac('Jcdos', '%.6f' % e1['Ts2']['Jc'])
mac('incAdos', pct(e1['Ts2']['inc_a'], 3)); mac('incCdos', pct(e1['Ts2']['inc_c'], 3))
gap = np.array([np.nan if g is None else g for g in e1['gap_ab']]); Ts = np.array(e1['Ts'])
i2 = int(np.argmin(abs(Ts - 2e-3))); mac('gapdos', sci(abs(gap[i2])))
sel = (Ts >= 5e-3) & np.isfinite(gap) & (gap > 0)
mac('pendGap', '%.1f' % np.polyfit(np.log(Ts[sel]), np.log(gap[sel]), 1)[0])
mac('gapcuarenta', sci(gap[-1])); mac('incAcuarenta', pct(e1['Ja'][-1]/e1['Jcont'] - 1, 1))
mac('pendA', '%.2f' % e1['pendiente'][0]); mac('pendC', '%.2f' % e1['pendiente'][2])
mac('TsInestC', '%.1f' % (1e3*e1['Ts_inestable_c']))
mac('residuoMax', sci(e1['residuo_max'])); mac('difHewerMax', sci(e1['dif_hewer_max']))
verif = np.array(e1['verif']); mac('verifSimMax', sci(max(verif[:, 3])))
mac('JCunoNL', '%.6f' % e1['J_C1_nolineal']); mac('JCunoLyap', '%.6f' % e1['J_C1_lyap'])
mac('difCunoNL', pct(e1['J_C1_nolineal']/e1['J_C1_lyap'] - 1, 1))
mac('pbhMin', sci(min(e1['pbh']))); mac('rangoOsc', '%d' % e1['osc']['rango'])
mac('Kados', vec(e1['Ts2']['Ka'], 3))
pb = np.array(e1['pbh'], float)
mac('pbhTsMin', '%.1f' % (1e3*Ts[int(np.argmin(pb))])); mac('pbhMax', sci(pb.max())); mac('pbhTsMax', '%.0f' % (1e3*Ts[int(np.argmax(pb))]))
mac('polRapido', '%.1f' % abs(min(ea))); mac('polInestable', '%.2f' % max(ea))
# ---------- E5.2 ----------
mac('TsCrit', '%.2f' % (1e3*R['Ts_critico_retardo'])); mac('TsCritKcero', '%.2f' % (1e3*e2['Ts_critico_K0']))
mac('TsCritPy', '%.2f' % (1e3*VP['Ts_critico_scipy'])); mac('TsCritDif', sci(VP['Ts_critico_dif']))
mac('rhoUncDos', '%.5f' % e2['Ts2']['rho_unc'])
mac('JndDos', '%.6f' % e2['Ts2']['J_nd']); mac('JuncDos', '%.6f' % e2['Ts2']['J_unc']); mac('JaugDos', '%.6f' % e2['Ts2']['J_aug'])
mac('incUncDos', pct(e2['Ts2']['inc_unc'], 2)); mac('incAugDos', pct(e2['Ts2']['inc_aug'], 2))
mac('Kzdos', vec(e2['Ts2']['Kz'], 3)); mac('difAugLyap', sci(e2['dif_aug_lyap']))
s = e2['sim']; s = s if isinstance(s, list) else [s]
mac('simTsA', '%.2f' % (1e3*s[0]['Ts'])); mac('simRhoA', '%.4f' % s[0]['rho']); mac('simExA', 'éxito' if s[0]['exito'] else 'fallo')
mac('simTsB', '%.2f' % (1e3*s[1]['Ts'])); mac('simRhoB', '%.4f' % s[1]['rho']); mac('simExB', 'éxito' if s[1]['exito'] else 'fallo')
mac('simAlfB', sci(s[1]['max_alpha_final']))
for nm, k in (('C1', 'Cuno'), ('C2', 'Cdos'), ('C3', 'Ctres'), ('C3b', 'Ctresb')):
    e = e2['esc'][nm]
    mac('Rnd' + k, '%.4f' % e['J_sin_retardo']); mac('Run' + k, '%.4f' % e['J_retardo_sin_comp']); mac('Rre' + k, '%.4f' % e['J_retardo_redisenado'])
mac('incAugCuarenta', pct(e2['inc_aug'][-1], 0))
# cambio relativo del costo al rediseñar con retardo (no lineal): negativo = mejora
dre = {nm: e2['esc'][nm]['J_retardo_redisenado']/e2['esc'][nm]['J_retardo_sin_comp'] - 1 for nm in ('C1', 'C2', 'C3', 'C3b')}
mej = [-dre[nm] for nm in ('C1', 'C3', 'C3b')]
mac('mejRedMin', pct(min(mej), 1)); mac('mejRedMax', pct(max(mej), 1)); mac('empRedCdos', pct(dre['C2'], 1))
# ---------- E5.3 ----------
he = e3['hewer']['err']; mac('hewerErr', r',\ '.join(sci(x) for x in he[:5]))
mac('muestrasConv', '%d' % R['muestras_convergencia']); mac('Nopt', '%d' % e3['N_optimo'])
mac('itConv', '%d' % round(R['muestras_convergencia']/e3['N_optimo']))
rq = [np.nan if v is None else v for v in e3['rep_N15']]
mac('repQuinceIgual', '%d' % sum(1 for v in rq if v == R['muestras_convergencia'])); mac('repQuinceTotal', '%d' % len(rq))
mac('repQuinceMin', '%d' % np.nanmin(rq)); mac('repQuinceMax', '%d' % np.nanmax(rq))
mac('hewerErrDos', sci(he[2]))
mac('rangoSinExp', '%d' % e3['sin_exploracion']['rango'])
ql = {q['N']: q for q in e3['ql_lineal']}
mac('errNcatorce', '%.2f' % ql[14]['err'][-1]); mac('errNquince', sci(ql[15]['err'][-1]))
qr = {q['N']: q for q in e3['ql_retardo']}
mac('muestrasRetardo', '%d' % qr[21]['muestras_tol']); mac('rangoRetVeinte', '%d' % min(qr[20]['rango']))
mac('errKitSigA', sci(e3['kit'][0]['err'])); mac('errKitSigB', sci(e3['kit'][1]['err'])); mac('errKitSigC', sci(e3['kit'][2]['err']))
mac('errKitRet', sci(e3['kit_retardo']['err']))
mac('Kql', vec(R['K_qlearning'], 3)); mac('Kdare', vec(R['K_dare'], 3)); mac('errKql', sci(R['e5_detalle']['err_K_qlearning']))
mac('rhoKcero', '%.4f' % e3['rho_K0'])
mac('difKdareKcero', '%.1f' % (100*np.linalg.norm(np.ravel(R['K_dare']) - np.ravel(R['K0']))/np.linalg.norm(np.ravel(R['K0']))))
mac('qlNumpy', '%d' % VP['qlearning_numpy_muestras_1e-6'])
# ---------- E5.4 ----------
E = np.array(e4['err_med'], float); S = np.array(e4['sesgo_rel'], float); SO = np.array(e4['subopt_med'], float)
I = np.array(e4['inestables'], float); sig = list(e4['sigs']); ix = sig.index(2.0)
mm = {m: i for i, m in enumerate(e4['metodos'])}
for m, k in (('Q-LS', 'QLS'), ('Q-IV', 'QIV'), ('Q-IV*', 'QIVx'), ('ID', 'ID'), ('ID*', 'IDx'), ('Q-LS*', 'QLSx')):
    mac('err' + k, pct(E[ix, -1, mm[m]], 1)); mac('ses' + k, pct(S[ix, -1, mm[m]], 1))
    mac('ins' + k, '%d' % I[ix, -1, mm[m]])
mac('errQIVcuatro', pct(E[sig.index(4.0), -1, mm['Q-IV']], 1)); mac('errIDcuatro', pct(E[sig.index(4.0), -1, mm['ID']], 1))
mac('sesQIVmil', pct(S[ix, 1, mm['Q-IV']], 1)); mac('sesQIVxmil', pct(S[ix, 1, mm['Q-IV*']], 1))
mac('sesQIVquin', pct(S[ix, 0, mm['Q-IV']], 1)); mac('sesQIVxquin', pct(S[ix, 0, mm['Q-IV*']], 1))
mac('insQIVquin', '%d' % I[ix, 0, mm['Q-IV']])
sc = np.array(e4['sesgo_comp'], float)
mac('sesCompQIV', vec(100*sc[ix, mm['Q-IV'], :], 0)); mac('sesCompQIVx', vec(100*sc[ix, mm['Q-IV*'], :], 0))
mac('Nmax', '%d' % e4['Ns'][-1]); mac('Kreal', vec(e4['K_realista'], 2)); mac('errKreal', pct(e4['err_K_realista'], 1))
mac('maxThetaExp', '%.3f' % max(e4['max_theta'])); mac('fracSatCuatro', pct(e4['frac_sat'][-1], 2))
# ---------- E5.5 ----------
mac('razonExpCuno', '%.0f' % (R['costo_exploracion']/R['C1']['J']))
mac('costoExp', '%.4f' % R['costo_exploracion']); mac('costoExpTeo', '%.4f' % R['e5_detalle']['costo_exploracion_teorico'])
mac('costoExpDif', pct(VP['dJ_simulado_vs_teorico'], 1))
dJm, dJt = e5['dJ_media'], e5['dJ_teorico']
mac('dJmedioA', '%.4f' % dJm[0]); mac('dJteoA', '%.4f' % dJt[0]); mac('dJmedioD', '%.4f' % dJm[-1]); mac('dJteoD', '%.4f' % dJt[-1])
mac('JbaseK', '%.4f' % e5['J_base_K0']); mac('costoExpRel', '%.0f' % e5['costo_exploracion_rel'])
mac('violExp', '%d' % sum(e5['viol_theta'])); mac('maxThetaExpC', '%.3f' % max(e5['max_theta']))
L = e5['linea']
for l, k in zip(L, ('A', 'B', 'C')):
    mac('lin' + k + 'ines', '%d' % sum(l['inestable'])); mac('lin' + k + 'viol', '%d' % sum(l['violacion']))
    mac('lin' + k + 'err', pct(float(np.median(l['err'])), 0)); mac('lin' + k + 'sat', pct(float(np.mean(l['frac_sat'])), 1))
ce = np.array(e5['comp']['err_med']); ci = np.array(e5['comp']['inestables'])
mac('compQIVins', '%d' % ci[:, 0].sum()); mac('compIDins', '%d' % ci[:, 1].sum())
mac('idCinco', sci(e5['id_sin_ruido_5muestras']))
# ---------- verificación SciPy ----------
mac('vpKdare', sci(VP['K_dare_vs_results'])); mac('vpVanLoan', sci(VP['van_loan_vs_cuadratura']))
mac('vpCostos', sci(VP['E5_1_costos_dif_max'])); mac('vpKz', sci(VP['Kz_vs_matlab'])); mac('vpJaug', sci(VP['J_redisenado_sim_vs_matlab']))
# ---------- escenarios ----------
for nm, k in (('C1', 'Cuno'), ('C2', 'Cdos'), ('C3', 'Ctres'), ('C3b', 'Ctresb')):
    c = R[nm]
    mac('J' + k, '%.4f' % c['J']); mac('ts' + k, '%.3f' % c['ts'] if c['ts'] is not None else r'\text{---}')
    mac('muc' + k, '%.2f' % c['max_uc']); mac('mu' + k, '%.2f' % c['max_u']); mac('fs' + k, '%.3f' % c['frac_sat'])
    mac('mth' + k, '%.3f' % c['max_theta']); mac('est' + k, c['estado'])
es = ld('escenarios.json'); mac('JbaseCuno', '%.4f' % es['base']['C1']['J'])
c4 = R['C4']
mac('CcuatroN', '%d' % c4['n']); mac('CcuatroExito', '%d' % c4['n_exito']); mac('CcuatroTasa', '%.3f' % c4['tasa_exito'])
mac('CcuatroJ', '%.4f' % c4['J']['media']); mac('CcuatroJd', '%.4f' % c4['J']['desv']); mac('CcuatroJp', '%.4f' % c4['J']['p95'])
mac('CcuatroTs', '%.3f' % c4['ts']['media']); mac('CcuatroUc', '%.2f' % c4['max_uc']['media']); mac('CcuatroUcp', '%.2f' % c4['max_uc']['p95'])
mac('CcuatroTh', '%.3f' % c4['max_theta']['p95'])
fall = c4['fallidos']; fall = fall if isinstance(fall, list) else [fall]
mac('CcuatroFallidos', ', '.join(str(x) for x in fall) if fall else 'ninguna')
os.makedirs('informe', exist_ok=True)
open(os.path.join('informe', 'numeros.tex'), 'w', encoding='utf-8').write('% Generado por python/macros_informe.py desde results.json y datos/*.json. No editar.\n' + '\n'.join(out) + '\n')
print('informe/numeros.tex: %d macros' % len(out))

# ---------- tablas generadas ----------
# E5.4: error mediano [%] (inestables de 20) por método y amplitud, N máximo
filas = []
for a, sg in enumerate(sig):
    celdas = ['%.1f' % sg]
    for m in ('Q-LS', 'Q-IV', 'Q-IV*', 'ID', 'ID*'):
        celdas.append('%.1f (%d)' % (100*E[a, -1, mm[m]], I[a, -1, mm[m]]))
    filas.append(' & '.join(celdas) + r' \\')
open(os.path.join('informe', 'tabla_e54.tex'), 'w', encoding='utf-8').write('\\begin{tabular}{lccccc}\n\\toprule\n$\\sigma_e$ [V] & Q-LS & Q-IV & Q-IV* & ID & ID*\\\\\\midrule\n' + '\n'.join(filas) + '\n\\bottomrule\n\\end{tabular}\n')
# E5.3: ganancias aprendidas en el simulador del kit
filas = [r'DARE (referencia) & $%s$ & --- \\' % vec(R['K_dare'], 3)]
for k in e3['kit']:
    filas.append(r'Q-learning, $\sigma_e=%.1f$~V & $%s$ & $%s$ \\' % (k['sig'], vec(k['K'], 3), sci(k['err'])))
open(os.path.join('informe', 'tabla_e53.tex'), 'w', encoding='utf-8').write('\\begin{tabular}{lcc}\n\\toprule\nCaso & $K$ & Error relativo\\\\\\midrule\n' + '\n'.join(filas) + '\n\\bottomrule\n\\end{tabular}\n')
print('tablas: informe/tabla_e54.tex, informe/tabla_e53.tex')

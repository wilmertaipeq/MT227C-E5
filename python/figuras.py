"""Figuras del informe del encargo E5 a partir de datos/*.json y trayectorias/*.csv.

Todas las cifras se leen de los archivos generados por run_all.m; este script no calcula
resultados, solo los dibuja. Uso: python3 -I python/figuras.py (desde la raíz del repositorio).
"""
import json
import os
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

D, F = 'datos', 'figuras'
os.makedirs(F, exist_ok=True)
plt.rcParams.update({'font.size': 9, 'axes.grid': True, 'grid.alpha': 0.35, 'lines.linewidth': 1.5,
                     'figure.dpi': 150, 'savefig.bbox': 'tight', 'legend.fontsize': 8,
                     'axes.spines.top': False, 'axes.spines.right': False})
C = {'a': '#1f5aa6', 'b': '#c0392b', 'c': '#333333', 'd': '#2e8b57', 'e': '#d68910', 'f': '#7d3c98'}
cargar = lambda n: json.load(open(os.path.join(D, n), encoding='utf-8'))
arr = lambda v: np.array([np.nan if x is None else x for x in v], float)


def ticks(ax, v, fmt='%g'):
    ax.set_xticks(v); ax.set_xticklabels([fmt % x for x in v]); ax.minorticks_off()


def guardar(fig, nombre):
    fig.savefig(os.path.join(F, nombre + '.pdf'))
    fig.savefig(os.path.join(F, nombre + '.png'))
    plt.close(fig)


# ---------------- E5.1 ----------------
e1 = cargar('e5_1.json')
Ts = 1e3*arr(e1['Ts']); Jc = e1['Jcont']
Ja, Jb, Jcm = arr(e1['Ja']), arr(e1['Jb']), arr(e1['Jc_em'])
fig, ax = plt.subplots(1, 2, figsize=(7.2, 3.0))
ax[0].loglog(Ts, Ja/Jc - 1, color=C['a'], label='(a) DARE, costo exacto')
ax[0].loglog(Ts, Jb/Jc - 1, '--', color=C['b'], label=r'(b) DARE, $Q_0T_s$, $R_0T_s$')
ax[0].loglog(Ts, Jcm/Jc - 1, '-.', color=C['c'], label=r'(c) $K_0$ emulada')
ti = e1['Ts_inestable_c']
if ti: ax[0].axvline(1e3*ti, color=C['c'], ls=':', lw=1); ax[0].text(1e3*ti*0.97, 2e-5, r'(c) inestable', rotation=90, ha='right', fontsize=7)
ax[0].plot(2, e1['Ts2']['inc_a'], 'o', color=C['a'], ms=4); ax[0].plot(2, e1['Ts2']['inc_c'], 'o', color=C['c'], ms=4)
ax[0].set_xlabel(r'$T_s$ [ms]'); ax[0].set_ylabel(r'$J/J_{\mathrm{cont}}-1$'); ax[0].legend(loc='upper left')
ax[0].set_title('Pérdida frente al óptimo continuo', fontsize=9)
g = arr(e1['gap_ab'])
ax[1].loglog(Ts, np.maximum(g, 1e-16), color=C['b'])
ax[1].axhspan(1e-17, 1e-12, color='0.85', alpha=0.6); ax[1].text(0.6, 3e-15, 'nivel de redondeo', fontsize=7)
ax[1].set_ylim(1e-16, 1e-2)
ax[1].set_xlabel(r'$T_s$ [ms]'); ax[1].set_ylabel(r'$(J_b-J_a)/J_a$'); ax[1].set_title('Pérdida de (b) frente a (a)', fontsize=9)
fig.tight_layout(); guardar(fig, 'e5_1_costo_vs_Ts')

fig, ax = plt.subplots(1, 2, figsize=(7.2, 2.8))
ax[0].semilogx(Ts, arr(e1['pbh']), color=C['a'])
ax[0].set_xlabel(r'$T_s$ [ms]'); ax[0].set_ylabel(r'$\min_\lambda \sigma_{\min}[\lambda I-A_d,\ B_d/\|B_d\|]$')
ax[0].set_title('Péndulo: autovalores reales, nunca se anula', fontsize=9); ax[0].set_ylim(bottom=0)
To, po = arr(e1['osc']['To']), arr(e1['osc']['pbh'])
w = e1['osc']['w']
ax[1].plot(To, po, color=C['b'])
for k in (1, 2):
    ax[1].axvline(k*np.pi/w, color='k', ls=':', lw=1)
ax[1].text(np.pi/w, max(po)*0.9, r' $T_s=\pi/\omega$', fontsize=7); ax[1].text(2*np.pi/w, max(po)*0.9, r' $2\pi/\omega$', fontsize=7)
ax[1].set_xlabel(r'$T_s$ [s]'); ax[1].set_ylabel('margen PBH'); ax[1].set_title(r'Oscilador $\omega=10$ rad/s: se pierde', fontsize=9)
fig.tight_layout(); guardar(fig, 'e5_1_controlabilidad')

# ---------------- E5.2 ----------------
e2 = cargar('e5_2.json')
T2 = 1e3*arr(e2['Ts'])
fig, ax = plt.subplots(1, 2, figsize=(7.2, 2.9))
ax[0].semilogx(T2, arr(e2['rho_unc']), color=C['a'], label=r'$K_a(T_s)$ sin compensar')
ax[0].semilogx(T2, arr(e2['rho_em']), '-.', color=C['c'], label=r'$K_0$ emulada')
ax[0].semilogx(T2, arr(e2['rho_aug']), '--', color=C['d'], label='rediseño aumentado')
ax[0].axhline(1, color='k', lw=0.8, ls=':')
ax[0].axvline(1e3*e2['Ts_critico'], color=C['a'], lw=0.8, ls=':')
ax[0].text(1e3*e2['Ts_critico']*1.05, 0.93, r'$T_{s,c}$ = %.2f ms' % (1e3*e2['Ts_critico']), fontsize=7)
ax[0].set_ylim(0.85, 1.15)
ax[0].set_xlabel(r'$T_s$ [ms]'); ax[0].set_ylabel(r'radio espectral'); ax[0].legend(loc='lower left')
ax[0].set_title('Una muestra de retardo', fontsize=9)
iu, ia = arr(e2['inc_unc']), arr(e2['inc_aug'])
ax[1].loglog(T2, iu, color=C['a'], label='sin compensar')
ax[1].loglog(T2, ia, '--', color=C['d'], label='rediseño (DARE aumentada)')
ax[1].set_xlabel(r'$T_s$ [ms]'); ax[1].set_ylabel(r'$J/J_{\mathrm{sin\ retardo}}-1$'); ax[1].legend(loc='upper left')
ax[1].set_title('Aumento de costo por el retardo', fontsize=9)
fig.tight_layout(); guardar(fig, 'e5_2_retardo')

# ---------------- E5.3 ----------------
e3 = cargar('e5_3.json')
fig, ax = plt.subplots(1, 3, figsize=(7.6, 2.7))
he = arr(e3['hewer']['err'])[:7]
ax[0].semilogy(range(len(he)), np.maximum(he, 1e-16), 'o-', color=C['a'], ms=3)
ax[0].set_xlabel('iteración $j$'); ax[0].set_ylabel(r'$\|K_j-K_{\mathrm{DARE}}\|/\|K_{\mathrm{DARE}}\|$')
ax[0].set_title('Hewer (con modelo)', fontsize=9)
cols = plt.cm.viridis(np.linspace(0, 0.9, len(e3['ql_lineal'])))
for q, cl in zip(e3['ql_lineal'], cols):
    ax[1].semilogy(arr(q['muestras']), np.maximum(arr(q['err']), 1e-16), 'o-', ms=2, color=cl, label=f"N = {q['N']}")
ax[1].axhline(1e-6, color='k', ls=':', lw=0.8)
ax[1].set_xlim(0, 400); ax[1].set_xlabel('muestras acumuladas'); ax[1].set_title('Q-learning, p = 15', fontsize=9)
ax[1].legend(fontsize=6, ncol=2, loc='lower right')
cols = plt.cm.plasma(np.linspace(0, 0.8, len(e3['ql_retardo'])))
for q, cl in zip(e3['ql_retardo'], cols):
    ax[2].semilogy(arr(q['muestras']), np.maximum(arr(q['err']), 1e-16), 'o-', ms=2, color=cl, label=f"N = {q['N']}")
ax[2].axhline(1e-6, color='k', ls=':', lw=0.8)
ax[2].set_xlim(0, 500); ax[2].set_xlabel('muestras acumuladas'); ax[2].set_title('Con retardo, p = 21', fontsize=9)
ax[2].legend(fontsize=6, ncol=2, loc='lower right')
fig.tight_layout(); guardar(fig, 'e5_3_convergencia')

# ---------------- E5.4 ----------------
e4 = cargar('e5_4.json')
sigs = arr(e4['sigs']); Ns = arr(e4['Ns']); met = e4['metodos']
err = np.array(e4['err_med'], float); ses = np.array(e4['sesgo_rel'], float); dsp = np.array(e4['disp_rel'], float)
fig, ax = plt.subplots(1, 2, figsize=(7.2, 2.9))
mk = ['s', 'o', 'o', '^', '^', 's']; ls = ['-', '-', '--', '-', '--', '--']
cl = [C['c'], C['b'], C['b'], C['a'], C['a'], C['c']]
for m in range(len(met)):
    ax[0].loglog(sigs, err[:, -1, m], ls[m], marker=mk[m], color=cl[m], ms=4, label=met[m])
ax[0].set_xlabel(r'$\sigma_e$ exploración [V]'); ax[0].set_ylabel('error relativo mediano de $K$')
ax[0].set_title('N = %d muestras, 20 semillas' % Ns[-1], fontsize=9); ax[0].legend(fontsize=7, ncol=2); ticks(ax[0], sigs)
ix = list(sigs).index(2.0)
for m in (1, 2, 3, 4):
    ax[1].loglog(Ns, ses[ix, :, m], ls[m], marker=mk[m], color=cl[m], ms=4, label=met[m] + ' sesgo')
ax[1].loglog(Ns, dsp[ix, :, 1], ':', color=C['b'], label='Q-IV dispersión')
ax[1].set_xlabel('muestras N'); ax[1].set_ylabel(r'$\|\bar K-K_{\mathrm{DARE}}\|/\|K_{\mathrm{DARE}}\|$')
ax[1].set_title(r'Sesgo frente a N ($\sigma_e$ = 2 V)', fontsize=9); ax[1].legend(fontsize=6.5); ticks(ax[1], Ns, '%d')
fig.tight_layout(); guardar(fig, 'e5_4_sesgo')

sc = np.array(e4['sesgo_comp'], float)        # sig x metodo x componente
fig, ax = plt.subplots(figsize=(5.2, 2.6))
lab = [r'$K_\theta$', r'$K_\alpha$', r'$K_{\dot\theta}$', r'$K_{\dot\alpha}$']
x = np.arange(4); wdt = 0.2
for j, m in enumerate((1, 2, 3, 4)):
    ax.bar(x + (j - 1.5)*wdt, 100*sc[ix, m, :], wdt, color=[C['b'], '#e6a39b', C['a'], '#9ab7e0'][j], label=met[m])
ax.axhline(0, color='k', lw=0.6); ax.set_xticks(x); ax.set_xticklabels(lab)
ax.set_ylabel(r'sesgo $(\bar K_i - K_i)/|K_i|$ [%]'); ax.legend(fontsize=7, ncol=4, loc='upper right')
ax.set_title(r'Sesgo por componente ($\sigma_e$ = 2 V, N = %d)' % Ns[-1], fontsize=9)
fig.tight_layout(); guardar(fig, 'e5_4_componentes')

# ---------------- E5.5 ----------------
e5 = cargar('e5_5.json')
s5 = arr(e5['sigs']); dJ = np.array(e5['dJ'], float)
fig, ax = plt.subplots(1, 2, figsize=(7.2, 2.9))
ax[0].errorbar(s5, dJ.mean(1), yerr=dJ.std(1), fmt='o', color=C['a'], ms=4, capsize=3, label='simulación (20 semillas)')
ss = np.linspace(0.4, 4.2, 50)
ax[0].plot(ss, e5['dJ_teorico'][0]/s5[0]**2*ss**2, '--', color=C['c'], label=r'$N\sigma_e^2(B_d^TP_{K_0}B_d+R_d)$')
ax[0].set_xscale('log'); ax[0].set_yscale('log')
ax[0].set_xlabel(r'$\sigma_e$ [V]'); ax[0].set_ylabel(r'$\Delta J$ en 5 s'); ax[0].legend(fontsize=7)
ax[0].set_title('Costo de la exploración', fontsize=9); ticks(ax[0], s5)
ce = np.array(e5['comp']['err_med'], float); ci = np.array(e5['comp']['inestables'], float)
ax[1].loglog(s5, ce[:, 0], 'o-', color=C['b'], ms=4, label='Q-learning (IV)')
ax[1].loglog(s5, ce[:, 1], '^-', color=C['a'], ms=4, label='identificación + DARE')
for i in range(len(s5)):
    ax[1].annotate('%d' % ci[i, 0], (s5[i], ce[i, 0]), textcoords='offset points', xytext=(3, 4), fontsize=6.5, color=C['b'])
    ax[1].annotate('%d' % ci[i, 1], (s5[i], ce[i, 1]), textcoords='offset points', xytext=(3, -9), fontsize=6.5, color=C['a'])
ax[1].set_xlabel(r'$\sigma_e$ [V]'); ax[1].set_ylabel('error relativo mediano de $K$'); ax[1].legend(fontsize=7)
ax[1].set_title('Mismos datos (cifras: ganancias inestables de 20)', fontsize=8.5); ticks(ax[1], s5)
fig.tight_layout(); guardar(fig, 'e5_5_exploracion')

lin = e5['linea']
fig, ax = plt.subplots(figsize=(5.0, 2.5))
etq = ['%s, N = %d' % (l['metodo'].upper(), l['N']) for l in lin]
x = np.arange(len(lin))
ax.bar(x - 0.2, [sum(l['inestable']) for l in lin], 0.4, color=C['b'], label='política final inestable')
ax.bar(x + 0.2, [sum(l['violacion']) for l in lin], 0.4, color=C['e'], label=r'violación $|\theta|>\pi/2$')
ax.set_xticks(x); ax.set_xticklabels(etq); ax.set_ylabel('corridas (de 10)'); ax.set_ylim(0, 10.5)
ax.legend(fontsize=7); ax.set_title(r'Aprendizaje en línea con datos realistas ($\sigma_e$ = 2 V)', fontsize=9)
fig.tight_layout(); guardar(fig, 'e5_5_linea')

# ---------------- Escenarios ----------------
if os.path.exists(os.path.join('trayectorias', 'C1.csv')):
    fig, ax = plt.subplots(3, 2, figsize=(7.2, 5.0), sharex='col')
    for j, nm in enumerate(['C1', 'C2']):
        M = np.genfromtxt(os.path.join('trayectorias', nm + '.csv'), delimiter=',', names=True)
        t = M['t']
        ax[0, j].plot(t, M['theta'], color=C['a'], label=r'$\theta$')
        ax[0, j].plot(t, M['theta_h'], ':', color=C['b'], label=r'$\hat\theta$')
        ax[1, j].plot(t, M['alpha'], color=C['a'], label=r'$\alpha$')
        ax[1, j].plot(t, M['alpha_h'], ':', color=C['b'], label=r'$\hat\alpha$')
        ax[2, j].plot(t, M['u_c'], color='0.6', lw=1, label=r'$u_c$')
        ax[2, j].plot(t, M['u'], color=C['c'], label=r'$u$')
        ax[2, j].axhline(10, color='k', ls=':', lw=0.7); ax[2, j].axhline(-10, color='k', ls=':', lw=0.7)
        ax[0, j].set_title(nm + r' con $K_{\mathrm{DARE}}$ ($T_s$ = 2 ms)', fontsize=9)
        ax[2, j].set_xlabel('t [s]')
        if nm == 'C2': ax[2, j].set_ylim(-40, 40)
        for i in range(3): ax[i, j].legend(fontsize=7, loc='upper right')
    ax[0, 0].set_ylabel(r'$\theta$ [rad]'); ax[1, 0].set_ylabel(r'$\alpha$ [rad]'); ax[2, 0].set_ylabel('u [V]')
    fig.tight_layout(); guardar(fig, 'escenarios_C1_C2')
print('Figuras escritas en', F)

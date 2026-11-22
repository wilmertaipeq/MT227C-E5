import json, numpy as np, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from scipy.linalg import expm, solve_continuous_are, solve_discrete_are
import os
AQUI=os.path.dirname(os.path.abspath(__file__))
W=os.path.join(AQUI,'..','..')+os.sep   # carpeta 02_Proyecto
O=os.path.join(AQUI,'fig')+os.sep
r=json.load(open(W+'results.json')); A=np.array(r['A'],float); B=np.array(r['B'],float).reshape(4,1)
C1,C2,C3='#2a78d6','#eb6834','#1baf7a'; T1,T2,GR='#0b0b0b','#52514e','#d9d8d4'
plt.rcParams.update({'font.size':9,'axes.edgecolor':T2,'axes.labelcolor':T1,'xtick.color':T2,'ytick.color':T2,
 'axes.spines.top':False,'axes.spines.right':False,'axes.grid':True,'grid.color':GR,'grid.linewidth':0.6,
 'lines.linewidth':2,'legend.frameon':False,'figure.dpi':150,'savefig.bbox':'tight','font.family':'DejaVu Sans'})
Q0=np.diag([(np.pi/4)**-2,(np.pi/36)**-2,0,0]); R0=0.01; x0=np.array([0,0.05,0,0])
def save(f,n): f.savefig(O+n+'.pdf'); plt.close(f)

# g01 polos y respuestas
f,ax=plt.subplots(1,2,figsize=(6.6,2.4))
ax[0].axvline(0,color=T2,lw=0.8); ax[0].axhline(0,color=T2,lw=0.8)
ax[0].axvspan(-3,0,color=C3,alpha=0.08); ax[0].axvspan(0,2,color=C2,alpha=0.08)
pts=[(-1.5,0,C1,'estable'),(1,0,C2,'inestable'),(-0.5,2,C3,'oscilante'),(-0.5,-2,C3,None)]
for x,y,c,l in pts: ax[0].plot(x,y,'x',color=c,ms=9,mew=2.5)
ax[0].text(-2.9,2.3,'estable\n(Re < 0)',color=T2,fontsize=8); ax[0].text(0.3,2.3,'inestable\n(Re > 0)',color=T2,fontsize=8)
ax[0].set_xlim(-3,2); ax[0].set_ylim(-3,3); ax[0].set_xlabel('Re(s)'); ax[0].set_ylabel('Im(s)'); ax[0].set_title('Polos en el plano s',fontsize=9)
t=np.linspace(0,4,400)
ax[1].plot(t,np.exp(-1.5*t),color=C1,label='s = −1.5: decae')
ax[1].plot(t,np.exp(1*t)/10,color=C2,label='s = +1: crece')
ax[1].plot(t,np.exp(-0.5*t)*np.cos(2*t),color=C3,label='s = −0.5 ± 2j: oscila y decae')
ax[1].set_ylim(-1,3); ax[1].set_xlabel('t [s]'); ax[1].set_title('Respuesta de cada modo',fontsize=9); ax[1].legend(fontsize=7,loc='upper left')
save(f,'g01_polos')

# g02 pendulo lazo abierto
ev=np.sort(np.linalg.eigvals(A).real)
f,ax=plt.subplots(1,2,figsize=(6.6,2.3))
ax[0].axhline(0,color=T2,lw=0.8); ax[0].axvline(0,color=T2,lw=0.8)
for e in ev:
    c=C2 if e>1e-6 else C1
    ax[0].plot(e,0,'x',color=c,ms=9,mew=2.5); ax[0].annotate('%.2f'%e if abs(e)>1e-6 else '0',(e,0),xytext=(0,8),textcoords='offset points',ha='center',fontsize=8,color=T1)
ax[0].set_xlim(-20,13); ax[0].set_ylim(-1,1); ax[0].set_yticks([]); ax[0].set_xlabel('Re(s) [1/s]'); ax[0].set_title('Autovalores de A (péndulo arriba)',fontsize=9)
t=np.linspace(0,0.35,300); al=[ (expm(A*tt)@x0)[1] for tt in t]
ax[1].plot(t,al,color=C2); ax[1].set_xlabel('t [s]'); ax[1].set_ylabel('α [rad]'); ax[1].set_title('Sin control: α(0) = 0.05 rad se dispara',fontsize=9)
save(f,'g02_lazo_abierto')

# g03 LQR para tres R
f,ax=plt.subplots(1,2,figsize=(6.6,2.4)); t=np.linspace(0,1.0,500)
for R,c,l in [(R0*10,C1,'R = 10·R0 (control caro)'),(R0,C2,'R = R0 (proyecto)'),(R0/10,C3,'R = R0/10 (control barato)')]:
    P=solve_continuous_are(A,B,Q0,np.array([[R]])); K=(B.T@P)/R; Acl=A-B@K
    X=np.array([expm(Acl*tt)@x0 for tt in t]); u=-(X@K.T).ravel()
    ax[0].plot(t,X[:,1],color=c,label=l); ax[1].plot(t,u,color=c)
ax[0].set_xlabel('t [s]'); ax[0].set_ylabel('α [rad]'); ax[0].set_title('Ángulo del péndulo',fontsize=9); ax[0].legend(fontsize=7)
ax[1].set_xlabel('t [s]'); ax[1].set_ylabel('u [V]'); ax[1].set_title('Voltaje pedido al motor',fontsize=9)
ax[1].axhline(-10,color=T2,lw=1,ls='--'); ax[1].text(0.55,-11.5,'límite −10 V',fontsize=7,color=T2)
save(f,'g03_lqr_R')

# g04 ZOH
f,ax=plt.subplots(figsize=(5.2,2.2)); t=np.linspace(0,1,500); s=np.sin(2*np.pi*t)*np.exp(-t)+0.3
Ts=0.1; tk=np.arange(0,1.0001,Ts); sk=np.sin(2*np.pi*tk)*np.exp(-tk)+0.3
ax.plot(t,s,color=C1,label='señal que calcula el controlador si fuera continuo')
ax.step(tk,sk,where='post',color=C2,label='u aplicada: se mantiene constante (ZOH)')
ax.plot(tk,sk,'o',color=C2,ms=5)
ax.set_xlabel('t [s]'); ax.set_ylabel('u'); ax.legend(fontsize=7,loc='upper right')
for k in range(3): ax.annotate('',xy=(tk[k+1],-0.75),xytext=(tk[k],-0.75),arrowprops=dict(arrowstyle='<->',color=T2,lw=0.8))
ax.text(0.03,-0.68,'Ts',fontsize=8,color=T2); ax.set_ylim(-0.85,1.3)
save(f,'g04_zoh')

# g05 s -> z
f,ax=plt.subplots(1,2,figsize=(6.6,2.9))
th=np.linspace(0,2*np.pi,300)
for a,Ts,ttl in [(ax[0],0.002,'Ts = 2 ms'),(ax[1],0.040,'Ts = 40 ms')]:
    a.plot(np.cos(th),np.sin(th),color=T2,lw=1); a.fill(np.cos(th),np.sin(th),color=C3,alpha=0.07)
    a.axhline(0,color=GR,lw=0.6); a.axvline(0,color=GR,lw=0.6)
    for e in ev:
        z=np.exp(e*Ts); c=C2 if e>1e-6 else C1
        a.plot(z,0,'x',color=c,ms=9,mew=2.5)
    a.set_aspect('equal'); a.set_xlim(-1.3,1.7); a.set_ylim(-1.3,1.3); a.set_title(ttl+r': $z = e^{\lambda T_s}$',fontsize=9)
    a.set_xlabel('Re(z)'); a.set_ylabel('Im(z)')
ax[0].text(-0.75,-0.25,'|z| < 1: estable',fontsize=8,color=T2)
ax[1].annotate('modo inestable\nz = 1.49',(np.exp(9.947*0.04),0),xytext=(1.05,0.6),fontsize=7,color=T1,arrowprops=dict(arrowstyle='->',color=T2,lw=0.8))
ax[0].annotate('todos amontonados\ncerca de z = 1',(1,0),xytext=(0.1,0.55),fontsize=7,color=T1,arrowprops=dict(arrowstyle='->',color=T2,lw=0.8))
save(f,'g05_s_a_z')

# g06 costo entre muestras (Ts=40 ms exagerado)
Ts=0.04
def vl(Q,R,Ts):
    F=np.zeros((5,5)); F[:4,:4]=A; F[:4,4:]=B; Wm=np.zeros((5,5)); Wm[:4,:4]=Q; Wm[4,4]=R
    E=expm(np.block([[-F.T,Wm],[np.zeros((5,5)),F]])*Ts); Wd=E[5:,5:].T@E[:5,5:]; Wd=(Wd+Wd.T)/2
    return E[5:,5:][:4,:4],E[5:,5:][:4,4:],Wd[:4,:4],Wd[:4,4:],Wd[4:,4:]
Ad,Bd,Qd,Nd,Rd=vl(Q0,R0,Ts); P=solve_discrete_are(Ad,Bd,Qd,Rd,s=Nd); K=np.linalg.solve(Rd+Bd.T@P@Bd,Bd.T@P@Ad+Nd.T)
tt=[];cc=[];x=x0.copy();rect=[]
for k in range(10):
    u=-(K@x)[0]
    for s in np.linspace(0,Ts,40,endpoint=False):
        F=np.zeros((5,5)); F[:4,:4]=A; F[:4,4:]=B; z=expm(F*s)@np.r_[x,u]; xs=z[:4]
        tt.append(k*Ts+s); cc.append(xs@Q0@xs+R0*u*u)
    rect.append((k*Ts, x@Q0@x+R0*u*u)); x=Ad@x+(Bd*u).ravel()
f,ax=plt.subplots(figsize=(5.4,2.3))
ax.fill_between(tt,cc,color=C1,alpha=0.18,lw=0); ax.plot(tt,cc,color=C1,label='costo instantáneo real xᵀQx + uᵀRu (su área es J exacto)')
for t0,h in rect: ax.add_patch(plt.Rectangle((t0,0),Ts,h,fill=False,ec=C2,lw=1.2))
ax.plot([],[],color=C2,lw=1.2,label='aproximación por rectángulos: (xₖᵀQxₖ + uₖᵀRuₖ)·Ts')
ax.set_xlabel('t [s]'); ax.set_ylabel('costo instantáneo'); ax.legend(fontsize=7); ax.set_xlim(0,0.4)
save(f,'g06_costo_entre_muestras')

# g08 Hewer
e3=json.load(open(W+'datos/e5_3.json')); he=np.array(e3['hewer']['err'][:6],float)
f,ax=plt.subplots(figsize=(4.4,2.3))
ax.semilogy(range(len(he)),he,'o-',color=C1,ms=6); ax.axhline(1e-6,color=C2,lw=1,ls='--'); ax.text(3.2,2e-6,'umbral 10⁻⁶',fontsize=7,color=C2)
for i,v in enumerate(he[:5]): ax.annotate('%.0e'%v,(i,v),xytext=(6,4),textcoords='offset points',fontsize=7,color=T1)
ax.set_xlabel('iteración j'); ax.set_ylabel('error relativo de Kⱼ'); ax.set_title('Iteración de política (Hewer): convergencia cuadrática',fontsize=9)
save(f,'g08_hewer')

# g09 cuantizacion
f,ax=plt.subplots(figsize=(5.2,2.2)); t=np.linspace(0,1,1000); x=0.06*np.sin(2*np.pi*1.2*t)*np.exp(-0.8*t)
q=2*np.pi/256; y=q*np.round(x/q)
ax.plot(t,x,color=C1,label='ángulo real'); ax.plot(t,y,color=C2,lw=1.5,label='lo que mide el encoder (escalones de q)')
ax.set_xlabel('t [s]'); ax.set_ylabel('ángulo [rad]'); ax.legend(fontsize=7); ax.set_title('Cuantización exagerada (256 cuentas/vuelta) para que se vea',fontsize=9)
save(f,'g09_cuantizacion')

# g10 errores en las variables
rng=np.random.default_rng(3); n=200; xt=rng.normal(0,1,n); yv=2*xt+rng.normal(0,0.3,n); xm=xt+rng.normal(0,0.8,n)
z_ins=xt+rng.normal(0,0.8,n)  # instrumento: otra medicion independiente
b_ls=np.sum(xm*yv)/np.sum(xm*xm); b_iv=np.sum(z_ins*yv)/np.sum(z_ins*xm)
f,ax=plt.subplots(figsize=(4.6,2.8)); ax.plot(xm,yv,'o',color=C1,ms=3,alpha=0.5,label='datos con x medido con ruido')
xx=np.linspace(-3.5,3.5,10)
ax.plot(xx,2*xx,color=T1,lw=1.5,ls='--',label='relación verdadera: pendiente 2')
ax.plot(xx,b_ls*xx,color=C2,label='mínimos cuadrados: pendiente %.2f (sesgo)'%b_ls)
ax.plot(xx,b_iv*xx,color=C3,label='variables instrumentales: %.2f'%b_iv)
ax.set_xlabel('x medido'); ax.set_ylabel('y'); ax.legend(fontsize=7,loc='upper left'); ax.set_title('Ejemplo sintético de errores en las variables',fontsize=9)
save(f,'g10_eiv')

# g11 exploracion
Ts=0.002; Ad,Bd,Qd,Nd,Rd=vl(Q0,R0,Ts); P=solve_discrete_are(Ad,Bd,Qd,Rd,s=Nd); K=np.linalg.solve(Rd+Bd.T@P@Bd,Bd.T@P@Ad+Nd.T)
rng=np.random.default_rng(1); N=500; xs=np.zeros(4); xe=np.zeros(4); U0=[];U1=[];A0=[];A1=[]
for k in range(N):
    e=2*rng.normal(); u1=-(K@xe)[0]+e
    U1.append(u1); A1.append(xe[1]); xe=Ad@xe+(Bd*u1).ravel()
t=np.arange(N)*Ts
f,ax=plt.subplots(1,2,figsize=(6.6,2.3))
ax[0].step(t,U1,where='post',color=C2,lw=0.8); ax[0].set_xlabel('t [s]'); ax[0].set_ylabel('u [V]'); ax[0].set_title('u = −Kx + e  (σ = 2 V)',fontsize=9)
ax[1].plot(t,np.array(A1)*180/np.pi,color=C1,lw=1.2); ax[1].set_xlabel('t [s]'); ax[1].set_ylabel('α [°]'); ax[1].set_title('α: décimas de grado',fontsize=9)
save(f,'g11_exploracion')
print('ok')

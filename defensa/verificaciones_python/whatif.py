import json, numpy as np, sys
from scipy.linalg import expm, solve_discrete_are, solve_discrete_lyapunov, solve_continuous_are
r=json.load(open(sys.argv[1])); A=np.array(r['A'],float); B=np.array(r['B'],float).reshape(4,1)
x0=np.array([0,0.05,0,0.])
Q0=np.diag([(np.pi/4)**-2,(np.pi/36)**-2,0,0]); R0=0.01
def vl(Q,R,Ts,A=A,B=B):
    F=np.zeros((5,5)); F[:4,:4]=A; F[:4,4:]=B; W=np.zeros((5,5)); W[:4,:4]=Q; W[4,4]=R
    E=expm(np.block([[-F.T,W],[np.zeros((5,5)),F]])*Ts); Wd=E[5:,5:].T@E[:5,5:]; Wd=(Wd+Wd.T)/2
    return E[5:,5:][:4,:4],E[5:,5:][:4,4:],Wd[:4,:4],Wd[:4,4:],Wd[4:,4:]
def design(Q,R,Ts):
    Ad,Bd,Qd,Nd,Rd=vl(Q,R,Ts); P=solve_discrete_are(Ad,Bd,Qd,Rd,s=Nd)
    K=np.linalg.solve(Rd+Bd.T@P@Bd,Bd.T@P@Ad+Nd.T); return Ad,Bd,Qd,Nd,Rd,K,P
def Jof(Ad,Bd,Qd,Nd,Rd,K):
    Acl=Ad-Bd@K
    if max(abs(np.linalg.eigvals(Acl)))>=1: return np.inf
    return x0@solve_discrete_lyapunov(Acl.T,Qd-Nd@K-K.T@Nd.T+K.T@Rd@K)@x0
def Jcont(Q,R):
    P=solve_continuous_are(A,B,Q,np.array([[R]])); return x0@P@x0, (B.T@P/R).ravel()
def rho_delay(K,Ad,Bd):
    M=np.block([[Ad,Bd],[-K,np.zeros((1,1))]]); return max(abs(np.linalg.eigvals(M)))
def tsc(Q,R,useK0=False):
    Jc,Kc=Jcont(Q,R)
    a,b=2e-3,0.2
    for _ in range(60):
        c=(a+b)/2; Ad,Bd,Qd,Nd,Rd,K,P=design(Q,R,c)
        if useK0: K=Kc.reshape(1,4)
        if rho_delay(K,Ad,Bd)>=1: b=c
        else: a=c
    return (a+b)/2
def row(name,Q,R,Ts=2e-3):
    Jc,Kc=Jcont(Q,R); Ad,Bd,Qd,Nd,Rd,K,P=design(Q,R,Ts)
    Ja=Jof(Ad,Bd,Qd,Nd,Rd,K)
    Pb=solve_discrete_are(Ad,Bd,Q*Ts,np.array([[R*Ts]])); Kb=np.linalg.solve(R*Ts+Bd.T@Pb@Bd,Bd.T@Pb@Ad); Jb=Jof(Ad,Bd,Qd,Nd,Rd,Kb)
    Jcc=Jof(Ad,Bd,Qd,Nd,Rd,Kc.reshape(1,4))
    u0=abs(K@x0)[0]
    print('%-28s K=%s  u0=%.2fV  Ja%%=%.3f Jb%%=%.3f Jc%%=%.3f  Tsc=%.2fms Tsc_K0=%.2fms'%(name,np.round(K.ravel(),2),u0,100*(Ja/Jc-1),100*(Jb/Jc-1),100*(Jcc/Jc-1),1e3*tsc(Q,R),1e3*tsc(Q,R,True)))
row('base',Q0,R0)
row('R0x10',Q0,R0*10); row('R0/10',Q0,R0/10)
row('Q_alpha x10',np.diag([(np.pi/4)**-2,10*(np.pi/36)**-2,0,0]),R0)
row('Q_theta x10',np.diag([10*(np.pi/4)**-2,(np.pi/36)**-2,0,0]),R0)
row('Q + vel 1',Q0+np.diag([0,0,1,1]),R0)
for Ts in [5e-3,10e-3,20e-3]: row('Ts=%g ms'%(Ts*1e3),Q0,R0,Ts)
print('eig A', np.round(np.linalg.eigvals(A),3))
print('--- Hewer desde K0 (continua base) ---')
_,Kc0=Jcont(Q0,R0); Kc0=Kc0.reshape(1,4)
for name,Q,R in [('base',Q0,R0),('R0x10',Q0,R0*10),('Q_alpha x10',np.diag([(np.pi/4)**-2,10*(np.pi/36)**-2,0,0]),R0),('R0/10',Q0,R0/10)]:
    Ad,Bd,Qd,Nd,Rd,Kopt,P=design(Q,R,2e-3); K=Kc0.copy(); errs=[]
    for j in range(15):
        Acl=Ad-Bd@K
        if max(abs(np.linalg.eigvals(Acl)))>=1: errs.append('inestable'); break
        Pk=solve_discrete_lyapunov(Acl.T,Qd-Nd@K-K.T@Nd.T+K.T@Rd@K)
        K=np.linalg.solve(Rd+Bd.T@Pk@Bd,Bd.T@Pk@Ad+Nd.T); errs.append(np.linalg.norm(K-Kopt)/np.linalg.norm(Kopt))
    e0=np.linalg.norm(Kc0-Kopt)/np.linalg.norm(Kopt)
    it=next((i+1 for i,e in enumerate(errs) if not isinstance(e,str) and e<1e-6),None)
    print(name,'err K0=%.3g'%e0,'iter<1e-6:',it,'-> muestras',None if it is None else 15*it, ['%.1e'%e if not isinstance(e,str) else e for e in errs[:5]])
print('--- 2 muestras de retardo ---')
def rho2(T):
    Ad,Bd,Qd,Nd,Rd,K,P=design(Q0,R0,T)
    M=np.zeros((6,6)); M[:4,:4]=Ad; M[:4,4:5]=Bd; M[4,5]=1; M[5,:4]=-K
    return max(abs(np.linalg.eigvals(M)))
a,b=2e-3,0.2
for _ in range(60):
    c=(a+b)/2
    if rho2(c)>=1: b=c
    else: a=c
print('Tsc 2 muestras = %.2f ms'%(1e3*(a+b)/2), 'rho2(2ms)=%.4f'%rho2(2e-3))

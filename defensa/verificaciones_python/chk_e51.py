import json, numpy as np, sys
from scipy.linalg import expm, solve_discrete_are, solve_discrete_lyapunov
r=json.load(open(sys.argv[1]))
A=np.array(r['A'],float); B=np.array(r['B'],float).reshape(4,1)
Q=np.diag([(np.pi/4)**-2,(np.pi/36)**-2,0,0]); R=np.array([[1/100.]])
x0=np.array([0,0.05,0,0.])
def vl(Ts):
    F=np.zeros((5,5)); F[:4,:4]=A; F[:4,4:]=B
    W=np.zeros((5,5)); W[:4,:4]=Q; W[4,4]=R[0,0]
    C=np.block([[-F.T,W],[np.zeros((5,5)),F]])*Ts
    E=expm(C); E22=E[5:,5:]; E12=E[:5,5:]; Wd=E22.T@E12; Wd=(Wd+Wd.T)/2
    return E22[:4,:4],E22[:4,4:],Wd[:4,:4],Wd[:4,4:],Wd[4:,4:]
def J(Ad,Bd,Qd,Nd,Rd,K):
    Acl=Ad-Bd@K; W=Qd-Nd@K-K.T@Nd.T+K.T@Rd@K
    if max(abs(np.linalg.eigvals(Acl)))>=1: return np.inf
    P=solve_discrete_lyapunov(Acl.T,W); return x0@P@x0
for Ts in [2e-3,10e-3,20e-3,30e-3,40e-3]:
    Ad,Bd,Qd,Nd,Rd=vl(Ts)
    Pa=solve_discrete_are(Ad,Bd,Qd,Rd,s=Nd); Ka=np.linalg.solve(Rd+Bd.T@Pa@Bd,Bd.T@Pa@Ad+Nd.T)
    Pb=solve_discrete_are(Ad,Bd,Q*Ts,R*Ts); Kb=np.linalg.solve(R*Ts+Bd.T@Pb@Bd,Bd.T@Pb@Ad)
    ja=J(Ad,Bd,Qd,Nd,Rd,Ka); jb=J(Ad,Bd,Qd,Nd,Rd,Kb)
    print(Ts*1e3, Ka.round(5), Kb.round(5), '%.3e'%((jb-ja)/ja), 'dK %.2e'%(np.linalg.norm(Ka-Kb)/np.linalg.norm(Ka)))

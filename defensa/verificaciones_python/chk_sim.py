import json, numpy as np, sys
from scipy.linalg import expm, solve_discrete_are
r=json.load(open(sys.argv[1])); A=np.array(r['A'],float); B=np.array(r['B'],float).reshape(4,1)
def vl(Q,R,Ts):
    F=np.zeros((5,5)); F[:4,:4]=A; F[:4,4:]=B; W=np.zeros((5,5)); W[:4,:4]=Q; W[4,4]=R
    E=expm(np.block([[-F.T,W],[np.zeros((5,5)),F]])*Ts); Wd=E[5:,5:].T@E[:5,5:]; Wd=(Wd+Wd.T)/2
    return E[5:,5:][:4,:4],E[5:,5:][:4,4:],Wd[:4,:4],Wd[:4,4:],Wd[4:,4:]
def Kd(Q,R,Ts):
    Ad,Bd,Qd,Nd,Rd=vl(Q,R,Ts); P=solve_discrete_are(Ad,Bd,Qd,Rd,s=Nd); return Ad,Bd,np.linalg.solve(Rd+Bd.T@P@Bd,Bd.T@P@Ad+Nd.T)
def rho(Q,R,Ts):
    Ad,Bd,K=Kd(Q,R,Ts); M=np.block([[Ad,Bd],[-K,np.zeros((1,1))]]); return max(abs(np.linalg.eigvals(M)))
def tsc(Q,R):
    a,b=2e-3,80e-3
    for _ in range(60):
        c=(a+b)/2
        if rho(Q,R,c)>=1: b=c
        else: a=c
    return (a+b)/2
Q0=np.diag([(np.pi/4)**-2,(np.pi/36)**-2,0,0])
for R in [0.01,0.1]:
    print('R0=',R,'K(2ms)=',Kd(Q0,R,2e-3)[2].round(3),'Tsc=%.2f ms'%(1e3*tsc(Q0,R)))

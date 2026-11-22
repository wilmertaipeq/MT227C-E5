import json, numpy as np, sys
from scipy.linalg import expm, solve_discrete_are, solve_discrete_lyapunov
r=json.load(open(sys.argv[1])); A=np.array(r['A'],float); B=np.array(r['B'],float).reshape(4,1)
x0=np.array([0,0.05,0,0.])
def run(Q,R):
    out=[]
    for Ts in [5e-3,10e-3,20e-3,40e-3]:
        F=np.zeros((5,5)); F[:4,:4]=A; F[:4,4:]=B; W=np.zeros((5,5)); W[:4,:4]=Q; W[4,4]=R
        E=expm(np.block([[-F.T,W],[np.zeros((5,5)),F]])*Ts); Wd=E[5:,5:].T@E[:5,5:]; Wd=(Wd+Wd.T)/2
        Ad,Bd=E[5:,5:][:4,:4],E[5:,5:][:4,4:]; Qd,Nd,Rd=Wd[:4,:4],Wd[:4,4:],Wd[4:,4:]
        J=lambda K: x0@solve_discrete_lyapunov((Ad-Bd@K).T,Qd-Nd@K-K.T@Nd.T+K.T@Rd@K)@x0
        Pa=solve_discrete_are(Ad,Bd,Qd,Rd,s=Nd); Ka=np.linalg.solve(Rd+Bd.T@Pa@Bd,Bd.T@Pa@Ad+Nd.T)
        Pb=solve_discrete_are(Ad,Bd,Q*Ts,np.array([[R*Ts]])); Kb=np.linalg.solve(R*Ts+Bd.T@Pb@Bd,Bd.T@Pb@Ad)
        out.append((J(Kb)-J(Ka))/J(Ka))
    out=np.array(out); print(['%.2e'%o for o in out], 'pendiente %.1f'%np.polyfit(np.log([5,10,20,40]),np.log(np.abs(out)),1)[0])
Q0=np.diag([(np.pi/4)**-2,(np.pi/36)**-2,0,0])
run(Q0,0.01)
run(Q0+np.diag([0,0,1,1]),0.01)

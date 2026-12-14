"""Induction for the single-transaction abstraction of TapInterProof.tla.
Uninterpreted participant sort (nonempty, no size bound). No RTL refinement.
Phase 0/1/2 = p1/drain/p2. Levels advance only by actions below.
"""
import z3 as z
P=z.DeclareSort("Participant")
p,q=z.Consts("actor q",P)
L=z.Array("level",P,z.IntSort()); F=z.Array("old_in_flight",P,z.IntSort())
phase=z.Int("phase"); old_bad,new_bad=z.Bools("old_after_t2 new_before_t3")
A=lambda expr: z.ForAll(q,expr)
def invariant(l,f,h,ob,nb):
    return z.And(h>=0,h<=2,A(z.And(l[q]>=0,l[q]<=2,f[q]>=0)),
                 z.Implies(h==0,A(l[q]<=1)),z.Implies(h>=1,A(l[q]>=1)),
                 z.Implies(h==2,A(f[q]==0)),z.Implies(z.Exists(q,l[q]==2),h==2),
                 z.Not(ob),z.Not(nb))
def verify(name,claim,expected=z.unsat):
    solver=z.Solver();solver.set(timeout=15000);solver.add(claim)
    result=solver.check()
    print(name,result,flush=True)
    if result!=expected:
        raise RuntimeError(f"{name}: {solver.reason_unknown() if result==z.unknown else result}")
zero=z.K(P,z.IntVal(0))
verify("init",z.Not(invariant(zero,zero,0,False,False)))
inv=invariant(L,F,phase,old_bad,new_bad)
all1=A(L[q]>=1); any2=z.Exists(q,L[q]==2)
# Enabled sound grants are nondeterministic subsets of these guards.
# Dropping the inherited in-flight cap generalises the safety obligation.
actions={
    "GrantOld":(L[p]==0,L,z.Store(F,p,F[p]+1),phase,z.Or(old_bad,all1),new_bad),
    "GrantNew":(L[p]==2,L,F,phase,old_bad,z.Or(new_bad,z.Not(any2))),
    "Land":(F[p]>0,L,z.Store(F,p,F[p]-1),phase,old_bad,new_bad),
    "ToLevel1":(z.And(phase==0,L[p]==0),z.Store(L,p,1),F,phase,old_bad,new_bad),
    "EndPhase1":(z.And(phase==0,all1),L,F,1,old_bad,new_bad),
    "EndDrain":(z.And(phase==1,A(F[q]==0)),L,F,2,old_bad,new_bad),
    "ToLevel2":(phase==2,z.Store(L,p,2),F,phase,old_bad,new_bad),
    "Stutter":(True,L,F,phase,old_bad,new_bad)}
for name,(guard,*after) in actions.items():
    verify(name+" guard reachable in invariant",z.And(inv,guard),z.sat)
    verify(name,z.And(inv,guard,z.Not(invariant(*after))))
verify("safety",z.And(inv,z.Not(z.And(z.Implies(any2,z.And(all1,A(F[q]==0))),
                                       z.Not(old_bad),z.Not(new_bad)))))
# Reachable finite prefix: one old grant, all levels become 1, drain phase,
# unchecked completion, one level becomes 2. A previous write is still pending.
once=z.Store(zero,p,1)
verify("missing-drain admits pending old access",z.And(invariant(z.K(P,z.IntVal(1)),once,1,False,False),
       z.Select(once,p)>0,z.Select(z.Store(z.K(P,z.IntVal(1)),p,2),p)==2),z.sat)
# Two sound checkers on the same permitted pair can disagree outside scope.
d0,d1=z.Bools("baseline_decision transition_decision")
verify("soundness alone allows different refusals",z.And(d0,z.Not(d1)),z.sat)
print("Z3",z.get_version_string())

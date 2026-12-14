--------------------- MODULE Dual ---------------------
EXTENDS Naturals, FiniteSets
CONSTANTS AliasBug, DrainBug
L == {1,2}
P == {"cpu","io"}
Scopes == {{1,2},{2,3},{3}}
VARIABLES phase, locked, epoch, pending, old, turn
vars == <<phase,locked,epoch,pending,old,turn>>
Init == /\ phase=[i \in L |-> "idle"]
        /\ locked=[i \in L |-> {}]
        /\ epoch=[i \in L |-> 0]
        /\ pending=[i \in L |-> {}]
        /\ old=[i \in L |-> FALSE]
        /\ turn=1
Can(i,s) == /\ phase[i]="idle" /\ epoch[i]<2
            /\ IF AliasBug THEN locked[3-i] # s ELSE locked[3-i] \cap s={}
Issue(i,s) == /\ Can(i,s)
              /\ phase'=[phase EXCEPT ![i]="withdraw"]
              /\ locked'=[locked EXCEPT ![i]=s]
              /\ epoch'=[epoch EXCEPT ![i]=@+1]
              /\ pending'=[pending EXCEPT ![i]=P]
              /\ old'=[old EXCEPT ![i]=TRUE]
              /\ turn'=3-i
Response(i,p,e) ==
    /\ phase[i] \in {"withdraw","grant"}
    /\ pending'=[pending EXCEPT ![i]=IF e=epoch[i] THEN @ \ {p} ELSE @]
    /\ UNCHANGED <<phase,locked,epoch,old,turn>>
Advance(i) ==
    /\ pending[i]={}
    /\ UNCHANGED <<old,epoch,turn>>
    /\ CASE phase[i]="withdraw" ->
         /\ phase'=[phase EXCEPT ![i]="drain"] /\ UNCHANGED <<locked,pending>>
       [] phase[i]="drain" ->
         /\ (~old[i] \/ DrainBug)
         /\ phase'=[phase EXCEPT ![i]="grant"]
         /\ pending'=[pending EXCEPT ![i]=P] /\ UNCHANGED locked
       [] phase[i]="grant" ->
         /\ phase'=[phase EXCEPT ![i]="idle"]
         /\ locked'=[locked EXCEPT ![i]={}] /\ UNCHANGED pending
       [] OTHER -> FALSE
Land(i) == /\ old[i] /\ old'=[old EXCEPT ![i]=FALSE]
           /\ UNCHANGED <<phase,locked,epoch,pending,turn>>
Serve(i) == Advance(i) \/ Land(i) \/ \E p \in P,e \in 0..2: Response(i,p,e)
Next == \E i \in L: Serve(i) \/ \E s \in Scopes: Issue(i,s)
Base == Init /\ [][Next]_vars
Spec == Base /\ \A i \in L : WF_vars(Serve(i))
Safe == /\ locked[1] \cap locked[2]={}
        /\ \A i \in L: phase[i]="grant" => ~old[i]
Completes == \A i \in L: (phase[i] # "idle") ~> (phase[i]="idle")
Witness == ~(phase[1]="grant" /\ phase[2]="grant" /\ epoch[1]=2 /\ epoch[2]=2)
=========================================================

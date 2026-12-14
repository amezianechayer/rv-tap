---- MODULE MC_NoSound_TTrace_1796856182 ----
EXTENDS MC_NoSound, Sequences, TLCExt, Toolbox, Naturals, TLC

_expression ==
    LET MC_NoSound_TEExpression == INSTANCE MC_NoSound_TEExpression
    IN MC_NoSound_TEExpression!expression
----

_trace ==
    LET MC_NoSound_TETrace == INSTANCE MC_NoSound_TETrace
    IN MC_NoSound_TETrace!trace
----

_inv ==
    ~(
        TLCGet("level") = Len(_TETrace)
        /\
        oldAfterT2 = (TRUE)
        /\
        lvl = ([c |-> 2, a |-> 1, b |-> 1])
        /\
        ph = ("p2")
        /\
        infl = ([c |-> 1, a |-> 0, b |-> 0])
        /\
        newBeforeT3 = (FALSE)
    )
----

_init ==
    /\ lvl = _TETrace[1].lvl
    /\ oldAfterT2 = _TETrace[1].oldAfterT2
    /\ ph = _TETrace[1].ph
    /\ newBeforeT3 = _TETrace[1].newBeforeT3
    /\ infl = _TETrace[1].infl
----

_next ==
    /\ \E i,j \in DOMAIN _TETrace:
        /\ \/ /\ j = i + 1
              /\ i = TLCGet("level")
        /\ lvl  = _TETrace[i].lvl
        /\ lvl' = _TETrace[j].lvl
        /\ oldAfterT2  = _TETrace[i].oldAfterT2
        /\ oldAfterT2' = _TETrace[j].oldAfterT2
        /\ ph  = _TETrace[i].ph
        /\ ph' = _TETrace[j].ph
        /\ newBeforeT3  = _TETrace[i].newBeforeT3
        /\ newBeforeT3' = _TETrace[j].newBeforeT3
        /\ infl  = _TETrace[i].infl
        /\ infl' = _TETrace[j].infl

\* Uncomment the ASSUME below to write the states of the error trace
\* to the given file in Json format. Note that you can pass any tuple
\* to `JsonSerialize`. For example, a sub-sequence of _TETrace.
    \* ASSUME
    \*     LET J == INSTANCE Json
    \*         IN J!JsonSerialize("MC_NoSound_TTrace_1796856182.json", _TETrace)

=============================================================================

 Note that you can extract this module `MC_NoSound_TEExpression`
  to a dedicated file to reuse `expression` (the module in the 
  dedicated `MC_NoSound_TEExpression.tla` file takes precedence 
  over the module `MC_NoSound_TEExpression` below).

---- MODULE MC_NoSound_TEExpression ----
EXTENDS MC_NoSound, Sequences, TLCExt, Toolbox, Naturals, TLC

expression == 
    [
        \* To hide variables of the `MC_NoSound` spec from the error trace,
        \* remove the variables below.  The trace will be written in the order
        \* of the fields of this record.
        lvl |-> lvl
        ,oldAfterT2 |-> oldAfterT2
        ,ph |-> ph
        ,newBeforeT3 |-> newBeforeT3
        ,infl |-> infl
        
        \* Put additional constant-, state-, and action-level expressions here:
        \* ,_stateNumber |-> _TEPosition
        \* ,_lvlUnchanged |-> lvl = lvl'
        
        \* Format the `lvl` variable as Json value.
        \* ,_lvlJson |->
        \*     LET J == INSTANCE Json
        \*     IN J!ToJson(lvl)
        
        \* Lastly, you may build expressions over arbitrary sets of states by
        \* leveraging the _TETrace operator.  For example, this is how to
        \* count the number of times a spec variable changed up to the current
        \* state in the trace.
        \* ,_lvlModCount |->
        \*     LET F[s \in DOMAIN _TETrace] ==
        \*         IF s = 1 THEN 0
        \*         ELSE IF _TETrace[s].lvl # _TETrace[s-1].lvl
        \*             THEN 1 + F[s-1] ELSE F[s-1]
        \*     IN F[_TEPosition - 1]
    ]

=============================================================================



Parsing and semantic processing can take forever if the trace below is long.
 In this case, it is advised to uncomment the module below to deserialize the
 trace from a generated binary file.

\*
\*---- MODULE MC_NoSound_TETrace ----
\*EXTENDS MC_NoSound, IOUtils, TLC
\*
\*trace == IODeserialize("MC_NoSound_TTrace_1796856182.bin", TRUE)
\*
\*=============================================================================
\*

---- MODULE MC_NoSound_TETrace ----
EXTENDS MC_NoSound, TLC

trace == 
    <<
    ([oldAfterT2 |-> FALSE,lvl |-> [c |-> 0, a |-> 0, b |-> 0],ph |-> "p1",infl |-> [c |-> 0, a |-> 0, b |-> 0],newBeforeT3 |-> FALSE]),
    ([oldAfterT2 |-> FALSE,lvl |-> [c |-> 0, a |-> 0, b |-> 0],ph |-> "p1",infl |-> [c |-> 1, a |-> 0, b |-> 0],newBeforeT3 |-> FALSE]),
    ([oldAfterT2 |-> FALSE,lvl |-> [c |-> 1, a |-> 0, b |-> 0],ph |-> "p1",infl |-> [c |-> 1, a |-> 0, b |-> 0],newBeforeT3 |-> FALSE]),
    ([oldAfterT2 |-> FALSE,lvl |-> [c |-> 1, a |-> 0, b |-> 0],ph |-> "p1",infl |-> [c |-> 0, a |-> 0, b |-> 0],newBeforeT3 |-> FALSE]),
    ([oldAfterT2 |-> FALSE,lvl |-> [c |-> 1, a |-> 1, b |-> 0],ph |-> "p1",infl |-> [c |-> 0, a |-> 0, b |-> 0],newBeforeT3 |-> FALSE]),
    ([oldAfterT2 |-> FALSE,lvl |-> [c |-> 1, a |-> 1, b |-> 1],ph |-> "p1",infl |-> [c |-> 0, a |-> 0, b |-> 0],newBeforeT3 |-> FALSE]),
    ([oldAfterT2 |-> FALSE,lvl |-> [c |-> 1, a |-> 1, b |-> 1],ph |-> "drain",infl |-> [c |-> 0, a |-> 0, b |-> 0],newBeforeT3 |-> FALSE]),
    ([oldAfterT2 |-> FALSE,lvl |-> [c |-> 1, a |-> 1, b |-> 1],ph |-> "p2",infl |-> [c |-> 0, a |-> 0, b |-> 0],newBeforeT3 |-> FALSE]),
    ([oldAfterT2 |-> TRUE,lvl |-> [c |-> 1, a |-> 1, b |-> 1],ph |-> "p2",infl |-> [c |-> 1, a |-> 0, b |-> 0],newBeforeT3 |-> FALSE]),
    ([oldAfterT2 |-> TRUE,lvl |-> [c |-> 2, a |-> 1, b |-> 1],ph |-> "p2",infl |-> [c |-> 1, a |-> 0, b |-> 0],newBeforeT3 |-> FALSE])
    >>
----


=============================================================================

---- CONFIG MC_NoSound_TTrace_1796856182 ----
CONSTANTS
    Part <- PartMC
    Chk <- ChkBad
    MaxInFlight = 2

INVARIANT
    _inv

CHECK_DEADLOCK
    \* CHECK_DEADLOCK off because of PROPERTY or INVARIANT above.
    FALSE

INIT
    _init

NEXT
    _next

CONSTANT
    _TETrace <- _trace

ALIAS
    _expression
=============================================================================
\* Generated on Wed Dec 09 23:43:03 CET 2026
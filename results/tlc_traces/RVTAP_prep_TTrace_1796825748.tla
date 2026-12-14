---- MODULE RVTAP_prep_TTrace_1796825748 ----
EXTENDS Sequences, TLCExt, RVTAP_prep, Toolbox, Naturals, TLC

_expression ==
    LET RVTAP_prep_TEExpression == INSTANCE RVTAP_prep_TEExpression
    IN RVTAP_prep_TEExpression!expression
----

_trace ==
    LET RVTAP_prep_TETrace == INSTANCE RVTAP_prep_TETrace
    IN RVTAP_prep_TETrace!trace
----

_inv ==
    ~(
        TLCGet("level") = Len(_TETrace)
        /\
        phase = ("done")
        /\
        inf = ({[e |-> 1, c |-> "dma", v |-> 0, pre |-> TRUE]})
        /\
        rd = ({1, 2})
        /\
        prot = ([cpu |-> FALSE, dma |-> FALSE])
        /\
        mem = (<<0, 0>>)
        /\
        active = (<<0, 0>>)
        /\
        snap = (<<0, 0>>)
    )
----

_init ==
    /\ rd = _TETrace[1].rd
    /\ prot = _TETrace[1].prot
    /\ mem = _TETrace[1].mem
    /\ active = _TETrace[1].active
    /\ phase = _TETrace[1].phase
    /\ inf = _TETrace[1].inf
    /\ snap = _TETrace[1].snap
----

_next ==
    /\ \E i,j \in DOMAIN _TETrace:
        /\ \/ /\ j = i + 1
              /\ i = TLCGet("level")
        /\ rd  = _TETrace[i].rd
        /\ rd' = _TETrace[j].rd
        /\ prot  = _TETrace[i].prot
        /\ prot' = _TETrace[j].prot
        /\ mem  = _TETrace[i].mem
        /\ mem' = _TETrace[j].mem
        /\ active  = _TETrace[i].active
        /\ active' = _TETrace[j].active
        /\ phase  = _TETrace[i].phase
        /\ phase' = _TETrace[j].phase
        /\ inf  = _TETrace[i].inf
        /\ inf' = _TETrace[j].inf
        /\ snap  = _TETrace[i].snap
        /\ snap' = _TETrace[j].snap

\* Uncomment the ASSUME below to write the states of the error trace
\* to the given file in Json format. Note that you can pass any tuple
\* to `JsonSerialize`. For example, a sub-sequence of _TETrace.
    \* ASSUME
    \*     LET J == INSTANCE Json
    \*         IN J!JsonSerialize("RVTAP_prep_TTrace_1796825748.json", _TETrace)

=============================================================================

 Note that you can extract this module `RVTAP_prep_TEExpression`
  to a dedicated file to reuse `expression` (the module in the 
  dedicated `RVTAP_prep_TEExpression.tla` file takes precedence 
  over the module `RVTAP_prep_TEExpression` below).

---- MODULE RVTAP_prep_TEExpression ----
EXTENDS Sequences, TLCExt, RVTAP_prep, Toolbox, Naturals, TLC

expression == 
    [
        \* To hide variables of the `RVTAP_prep` spec from the error trace,
        \* remove the variables below.  The trace will be written in the order
        \* of the fields of this record.
        rd |-> rd
        ,prot |-> prot
        ,mem |-> mem
        ,active |-> active
        ,phase |-> phase
        ,inf |-> inf
        ,snap |-> snap
        
        \* Put additional constant-, state-, and action-level expressions here:
        \* ,_stateNumber |-> _TEPosition
        \* ,_rdUnchanged |-> rd = rd'
        
        \* Format the `rd` variable as Json value.
        \* ,_rdJson |->
        \*     LET J == INSTANCE Json
        \*     IN J!ToJson(rd)
        
        \* Lastly, you may build expressions over arbitrary sets of states by
        \* leveraging the _TETrace operator.  For example, this is how to
        \* count the number of times a spec variable changed up to the current
        \* state in the trace.
        \* ,_rdModCount |->
        \*     LET F[s \in DOMAIN _TETrace] ==
        \*         IF s = 1 THEN 0
        \*         ELSE IF _TETrace[s].rd # _TETrace[s-1].rd
        \*             THEN 1 + F[s-1] ELSE F[s-1]
        \*     IN F[_TEPosition - 1]
    ]

=============================================================================



Parsing and semantic processing can take forever if the trace below is long.
 In this case, it is advised to uncomment the module below to deserialize the
 trace from a generated binary file.

\*
\*---- MODULE RVTAP_prep_TETrace ----
\*EXTENDS IOUtils, RVTAP_prep, TLC
\*
\*trace == IODeserialize("RVTAP_prep_TTrace_1796825748.bin", TRUE)
\*
\*=============================================================================
\*

---- MODULE RVTAP_prep_TETrace ----
EXTENDS RVTAP_prep, TLC

trace == 
    <<
    ([phase |-> "idle",inf |-> {},rd |-> {},prot |-> [cpu |-> FALSE, dma |-> FALSE],mem |-> <<0, 0>>,active |-> <<0, 0>>,snap |-> <<0, 0>>]),
    ([phase |-> "idle",inf |-> {[e |-> 1, c |-> "dma", v |-> 0, pre |-> FALSE]},rd |-> {},prot |-> [cpu |-> FALSE, dma |-> FALSE],mem |-> <<0, 0>>,active |-> <<0, 0>>,snap |-> <<0, 0>>]),
    ([phase |-> "install",inf |-> {[e |-> 1, c |-> "dma", v |-> 0, pre |-> TRUE]},rd |-> {},prot |-> [cpu |-> FALSE, dma |-> FALSE],mem |-> <<0, 0>>,active |-> <<0, 0>>,snap |-> <<0, 0>>]),
    ([phase |-> "install",inf |-> {[e |-> 1, c |-> "dma", v |-> 0, pre |-> TRUE]},rd |-> {},prot |-> [cpu |-> TRUE, dma |-> FALSE],mem |-> <<0, 0>>,active |-> <<0, 0>>,snap |-> <<0, 0>>]),
    ([phase |-> "install",inf |-> {[e |-> 1, c |-> "dma", v |-> 0, pre |-> TRUE]},rd |-> {},prot |-> [cpu |-> TRUE, dma |-> TRUE],mem |-> <<0, 0>>,active |-> <<0, 0>>,snap |-> <<0, 0>>]),
    ([phase |-> "read",inf |-> {[e |-> 1, c |-> "dma", v |-> 0, pre |-> TRUE]},rd |-> {},prot |-> [cpu |-> TRUE, dma |-> TRUE],mem |-> <<0, 0>>,active |-> <<0, 0>>,snap |-> <<0, 0>>]),
    ([phase |-> "read",inf |-> {[e |-> 1, c |-> "dma", v |-> 0, pre |-> TRUE]},rd |-> {1},prot |-> [cpu |-> TRUE, dma |-> TRUE],mem |-> <<0, 0>>,active |-> <<0, 0>>,snap |-> <<0, 0>>]),
    ([phase |-> "read",inf |-> {[e |-> 1, c |-> "dma", v |-> 0, pre |-> TRUE]},rd |-> {1, 2},prot |-> [cpu |-> TRUE, dma |-> TRUE],mem |-> <<0, 0>>,active |-> <<0, 0>>,snap |-> <<0, 0>>]),
    ([phase |-> "prepared",inf |-> {[e |-> 1, c |-> "dma", v |-> 0, pre |-> TRUE]},rd |-> {1, 2},prot |-> [cpu |-> TRUE, dma |-> TRUE],mem |-> <<0, 0>>,active |-> <<0, 0>>,snap |-> <<0, 0>>]),
    ([phase |-> "done",inf |-> {[e |-> 1, c |-> "dma", v |-> 0, pre |-> TRUE]},rd |-> {1, 2},prot |-> [cpu |-> FALSE, dma |-> FALSE],mem |-> <<0, 0>>,active |-> <<0, 0>>,snap |-> <<0, 0>>])
    >>
----


=============================================================================

---- CONFIG RVTAP_prep_TTrace_1796825748 ----
CONSTANTS
    Ctrl = { "cpu" , "dma" }
    PROT = { "cpu" , "dma" }
    DRAIN = FALSE
    Entries = { 1 , 2 }
    Vals = { 0 , 1 }
    MaxInf = 2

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
\* Generated on Wed Dec 09 15:15:50 CET 2026
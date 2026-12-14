---- MODULE RVTAP_prep2_TTrace_1796830175 ----
EXTENDS Sequences, TLCExt, Toolbox, RVTAP_prep2, Naturals, TLC

_expression ==
    LET RVTAP_prep2_TEExpression == INSTANCE RVTAP_prep2_TEExpression
    IN RVTAP_prep2_TEExpression!expression
----

_trace ==
    LET RVTAP_prep2_TETrace == INSTANCE RVTAP_prep2_TETrace
    IN RVTAP_prep2_TETrace!trace
----

_inv ==
    ~(
        TLCGet("level") = Len(_TETrace)
        /\
        phase = ("done")
        /\
        inf = ({[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]})
        /\
        rd = ({"e1", "e2"})
        /\
        cache = ([e1 |-> 9, e2 |-> 9])
        /\
        prot = ({})
        /\
        mem = ([e1 |-> 1, e2 |-> 1])
        /\
        nid = (2)
        /\
        active = ([e1 |-> 1, e2 |-> 1])
        /\
        snap = ([e1 |-> 1, e2 |-> 1])
    )
----

_init ==
    /\ nid = _TETrace[1].nid
    /\ rd = _TETrace[1].rd
    /\ prot = _TETrace[1].prot
    /\ mem = _TETrace[1].mem
    /\ active = _TETrace[1].active
    /\ phase = _TETrace[1].phase
    /\ cache = _TETrace[1].cache
    /\ inf = _TETrace[1].inf
    /\ snap = _TETrace[1].snap
----

_next ==
    /\ \E i,j \in DOMAIN _TETrace:
        /\ \/ /\ j = i + 1
              /\ i = TLCGet("level")
        /\ nid  = _TETrace[i].nid
        /\ nid' = _TETrace[j].nid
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
        /\ cache  = _TETrace[i].cache
        /\ cache' = _TETrace[j].cache
        /\ inf  = _TETrace[i].inf
        /\ inf' = _TETrace[j].inf
        /\ snap  = _TETrace[i].snap
        /\ snap' = _TETrace[j].snap

\* Uncomment the ASSUME below to write the states of the error trace
\* to the given file in Json format. Note that you can pass any tuple
\* to `JsonSerialize`. For example, a sub-sequence of _TETrace.
    \* ASSUME
    \*     LET J == INSTANCE Json
    \*         IN J!JsonSerialize("RVTAP_prep2_TTrace_1796830175.json", _TETrace)

=============================================================================

 Note that you can extract this module `RVTAP_prep2_TEExpression`
  to a dedicated file to reuse `expression` (the module in the 
  dedicated `RVTAP_prep2_TEExpression.tla` file takes precedence 
  over the module `RVTAP_prep2_TEExpression` below).

---- MODULE RVTAP_prep2_TEExpression ----
EXTENDS Sequences, TLCExt, Toolbox, RVTAP_prep2, Naturals, TLC

expression == 
    [
        \* To hide variables of the `RVTAP_prep2` spec from the error trace,
        \* remove the variables below.  The trace will be written in the order
        \* of the fields of this record.
        nid |-> nid
        ,rd |-> rd
        ,prot |-> prot
        ,mem |-> mem
        ,active |-> active
        ,phase |-> phase
        ,cache |-> cache
        ,inf |-> inf
        ,snap |-> snap
        
        \* Put additional constant-, state-, and action-level expressions here:
        \* ,_stateNumber |-> _TEPosition
        \* ,_nidUnchanged |-> nid = nid'
        
        \* Format the `nid` variable as Json value.
        \* ,_nidJson |->
        \*     LET J == INSTANCE Json
        \*     IN J!ToJson(nid)
        
        \* Lastly, you may build expressions over arbitrary sets of states by
        \* leveraging the _TETrace operator.  For example, this is how to
        \* count the number of times a spec variable changed up to the current
        \* state in the trace.
        \* ,_nidModCount |->
        \*     LET F[s \in DOMAIN _TETrace] ==
        \*         IF s = 1 THEN 0
        \*         ELSE IF _TETrace[s].nid # _TETrace[s-1].nid
        \*             THEN 1 + F[s-1] ELSE F[s-1]
        \*     IN F[_TEPosition - 1]
    ]

=============================================================================



Parsing and semantic processing can take forever if the trace below is long.
 In this case, it is advised to uncomment the module below to deserialize the
 trace from a generated binary file.

\*
\*---- MODULE RVTAP_prep2_TETrace ----
\*EXTENDS IOUtils, RVTAP_prep2, TLC
\*
\*trace == IODeserialize("RVTAP_prep2_TTrace_1796830175.bin", TRUE)
\*
\*=============================================================================
\*

---- MODULE RVTAP_prep2_TETrace ----
EXTENDS RVTAP_prep2, TLC

trace == 
    <<
    ([phase |-> "idle",inf |-> {},rd |-> {},cache |-> [e1 |-> 9, e2 |-> 9],prot |-> {},mem |-> [e1 |-> 0, e2 |-> 0],nid |-> 0,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "idle",inf |-> {[e |-> "e1", p |-> "hart", id |-> 0, st |-> "inflight", pre |-> FALSE]},rd |-> {},cache |-> [e1 |-> 9, e2 |-> 9],prot |-> {},mem |-> [e1 |-> 0, e2 |-> 0],nid |-> 1,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "idle",inf |-> {[e |-> "e1", p |-> "hart", id |-> 0, st |-> "inflight", pre |-> FALSE], [e |-> "e1", p |-> "dma1", id |-> 1, st |-> "inflight", pre |-> FALSE]},rd |-> {},cache |-> [e1 |-> 9, e2 |-> 9],prot |-> {},mem |-> [e1 |-> 0, e2 |-> 0],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "idle",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "inflight", pre |-> FALSE]},rd |-> {},cache |-> [e1 |-> 2, e2 |-> 9],prot |-> {},mem |-> [e1 |-> 0, e2 |-> 0],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "idle",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> FALSE]},rd |-> {},cache |-> [e1 |-> 2, e2 |-> 9],prot |-> {},mem |-> [e1 |-> 0, e2 |-> 0],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "install",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]},rd |-> {},cache |-> [e1 |-> 2, e2 |-> 9],prot |-> {},mem |-> [e1 |-> 0, e2 |-> 0],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "install",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]},rd |-> {},cache |-> [e1 |-> 2, e2 |-> 9],prot |-> {"cpu"},mem |-> [e1 |-> 0, e2 |-> 0],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "install",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]},rd |-> {},cache |-> [e1 |-> 2, e2 |-> 9],prot |-> {"cpu", "chk1"},mem |-> [e1 |-> 0, e2 |-> 0],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "drain",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]},rd |-> {},cache |-> [e1 |-> 2, e2 |-> 9],prot |-> {"cpu", "chk1"},mem |-> [e1 |-> 0, e2 |-> 0],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "write",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]},rd |-> {},cache |-> [e1 |-> 2, e2 |-> 9],prot |-> {"cpu", "chk1"},mem |-> [e1 |-> 0, e2 |-> 0],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "flush",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]},rd |-> {},cache |-> [e1 |-> 1, e2 |-> 1],prot |-> {"cpu", "chk1"},mem |-> [e1 |-> 0, e2 |-> 0],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "read",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]},rd |-> {},cache |-> [e1 |-> 9, e2 |-> 9],prot |-> {"cpu", "chk1"},mem |-> [e1 |-> 1, e2 |-> 1],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 0, e2 |-> 0]]),
    ([phase |-> "read",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]},rd |-> {"e1"},cache |-> [e1 |-> 9, e2 |-> 9],prot |-> {"cpu", "chk1"},mem |-> [e1 |-> 1, e2 |-> 1],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 1, e2 |-> 0]]),
    ([phase |-> "read",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]},rd |-> {"e1", "e2"},cache |-> [e1 |-> 9, e2 |-> 9],prot |-> {"cpu", "chk1"},mem |-> [e1 |-> 1, e2 |-> 1],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 1, e2 |-> 1]]),
    ([phase |-> "prepared",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]},rd |-> {"e1", "e2"},cache |-> [e1 |-> 9, e2 |-> 9],prot |-> {"cpu", "chk1"},mem |-> [e1 |-> 1, e2 |-> 1],nid |-> 2,active |-> [e1 |-> 0, e2 |-> 0],snap |-> [e1 |-> 1, e2 |-> 1]]),
    ([phase |-> "done",inf |-> {[e |-> "e1", p |-> "dma1", id |-> 1, st |-> "acked", pre |-> TRUE]},rd |-> {"e1", "e2"},cache |-> [e1 |-> 9, e2 |-> 9],prot |-> {},mem |-> [e1 |-> 1, e2 |-> 1],nid |-> 2,active |-> [e1 |-> 1, e2 |-> 1],snap |-> [e1 |-> 1, e2 |-> 1]])
    >>
----


=============================================================================

---- CONFIG RVTAP_prep2_TTrace_1796830175 ----
CONSTANTS
    PATHS = { "hart" , "dma1" }
    PROT = { "cpu" , "chk1" }
    DRAIN = TRUE
    DRAINPT = "acked"
    POSTED = TRUE
    COHERENT = FALSE
    FLUSH = TRUE
    CANDW = "after"
    MaxId = 3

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
\* Generated on Wed Dec 09 16:29:37 CET 2026
---- MODULE RVTAP_series_TTrace_1796830064 ----
EXTENDS Sequences, TLCExt, RVTAP_series, Toolbox, Naturals, TLC

_expression ==
    LET RVTAP_series_TEExpression == INSTANCE RVTAP_series_TEExpression
    IN RVTAP_series_TEExpression!expression
----

_trace ==
    LET RVTAP_series_TETrace == INSTANCE RVTAP_series_TETrace
    IN RVTAP_series_TETrace!trace
----

_inv ==
    ~(
        TLCGet("level") = Len(_TETrace)
        /\
        phase = ("p2")
        /\
        tx = ({[pa |-> "a2", id |-> 0, d |-> "dx"]})
        /\
        viol = ({"Union", "AInterNew"})
        /\
        nid = (1)
        /\
        lv = ([iommu |-> 1, chk |-> 2])
        /\
        tlb = ([v1 |-> "a1", v2 |-> "a2"])
    )
----

_init ==
    /\ nid = _TETrace[1].nid
    /\ lv = _TETrace[1].lv
    /\ tx = _TETrace[1].tx
    /\ phase = _TETrace[1].phase
    /\ tlb = _TETrace[1].tlb
    /\ viol = _TETrace[1].viol
----

_next ==
    /\ \E i,j \in DOMAIN _TETrace:
        /\ \/ /\ j = i + 1
              /\ i = TLCGet("level")
        /\ nid  = _TETrace[i].nid
        /\ nid' = _TETrace[j].nid
        /\ lv  = _TETrace[i].lv
        /\ lv' = _TETrace[j].lv
        /\ tx  = _TETrace[i].tx
        /\ tx' = _TETrace[j].tx
        /\ phase  = _TETrace[i].phase
        /\ phase' = _TETrace[j].phase
        /\ tlb  = _TETrace[i].tlb
        /\ tlb' = _TETrace[j].tlb
        /\ viol  = _TETrace[i].viol
        /\ viol' = _TETrace[j].viol

\* Uncomment the ASSUME below to write the states of the error trace
\* to the given file in Json format. Note that you can pass any tuple
\* to `JsonSerialize`. For example, a sub-sequence of _TETrace.
    \* ASSUME
    \*     LET J == INSTANCE Json
    \*         IN J!JsonSerialize("RVTAP_series_TTrace_1796830064.json", _TETrace)

=============================================================================

 Note that you can extract this module `RVTAP_series_TEExpression`
  to a dedicated file to reuse `expression` (the module in the 
  dedicated `RVTAP_series_TEExpression.tla` file takes precedence 
  over the module `RVTAP_series_TEExpression` below).

---- MODULE RVTAP_series_TEExpression ----
EXTENDS Sequences, TLCExt, RVTAP_series, Toolbox, Naturals, TLC

expression == 
    [
        \* To hide variables of the `RVTAP_series` spec from the error trace,
        \* remove the variables below.  The trace will be written in the order
        \* of the fields of this record.
        nid |-> nid
        ,lv |-> lv
        ,tx |-> tx
        ,phase |-> phase
        ,tlb |-> tlb
        ,viol |-> viol
        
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
\*---- MODULE RVTAP_series_TETrace ----
\*EXTENDS IOUtils, RVTAP_series, TLC
\*
\*trace == IODeserialize("RVTAP_series_TTrace_1796830064.bin", TRUE)
\*
\*=============================================================================
\*

---- MODULE RVTAP_series_TETrace ----
EXTENDS RVTAP_series, TLC

trace == 
    <<
    ([phase |-> "idle",tx |-> {},viol |-> {},nid |-> 0,lv |-> [iommu |-> 0, chk |-> 0],tlb |-> [v1 |-> "empty", v2 |-> "empty"]]),
    ([phase |-> "idle",tx |-> {},viol |-> {},nid |-> 0,lv |-> [iommu |-> 0, chk |-> 0],tlb |-> [v1 |-> "a1", v2 |-> "empty"]]),
    ([phase |-> "idle",tx |-> {},viol |-> {},nid |-> 0,lv |-> [iommu |-> 0, chk |-> 0],tlb |-> [v1 |-> "a1", v2 |-> "a2"]]),
    ([phase |-> "p1",tx |-> {},viol |-> {},nid |-> 0,lv |-> [iommu |-> 0, chk |-> 0],tlb |-> [v1 |-> "a1", v2 |-> "a2"]]),
    ([phase |-> "p1",tx |-> {},viol |-> {},nid |-> 0,lv |-> [iommu |-> 1, chk |-> 0],tlb |-> [v1 |-> "a1", v2 |-> "a2"]]),
    ([phase |-> "p1",tx |-> {},viol |-> {},nid |-> 0,lv |-> [iommu |-> 1, chk |-> 1],tlb |-> [v1 |-> "a1", v2 |-> "a2"]]),
    ([phase |-> "drain",tx |-> {},viol |-> {},nid |-> 0,lv |-> [iommu |-> 1, chk |-> 1],tlb |-> [v1 |-> "a1", v2 |-> "a2"]]),
    ([phase |-> "p2",tx |-> {},viol |-> {},nid |-> 0,lv |-> [iommu |-> 1, chk |-> 1],tlb |-> [v1 |-> "a1", v2 |-> "a2"]]),
    ([phase |-> "p2",tx |-> {},viol |-> {},nid |-> 0,lv |-> [iommu |-> 1, chk |-> 2],tlb |-> [v1 |-> "a1", v2 |-> "a2"]]),
    ([phase |-> "p2",tx |-> {[pa |-> "a2", id |-> 0, d |-> "dx"]},viol |-> {"Union", "AInterNew"},nid |-> 1,lv |-> [iommu |-> 1, chk |-> 2],tlb |-> [v1 |-> "a1", v2 |-> "a2"]])
    >>
----


=============================================================================

---- CONFIG RVTAP_series_TTrace_1796830064 ----
CONSTANTS
    MODE = "inter"
    INVAL = FALSE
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
\* Generated on Wed Dec 09 16:27:46 CET 2026
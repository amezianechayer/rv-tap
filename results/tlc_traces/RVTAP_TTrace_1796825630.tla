---- MODULE RVTAP_TTrace_1796825630 ----
EXTENDS Sequences, TLCExt, RVTAP, Toolbox, Naturals, TLC, RVTAP_TEConstants

_expression ==
    LET RVTAP_TEExpression == INSTANCE RVTAP_TEExpression
    IN RVTAP_TEExpression!expression
----

_trace ==
    LET RVTAP_TETrace == INSTANCE RVTAP_TETrace
    IN RVTAP_TETrace!trace
----

_prop ==
    ~(([]<>(
            phase = ("committed")
            /\
            p2 = (TRUE)
            /\
            tx = ({[c |-> "dma", a |-> <<"X", "a1">>, pol |-> "old"]})
            /\
            cfg = ([cpu |-> "new", dma |-> "new"])
            /\
            crashed = (FALSE)
    ))/\([]<>(
            phase = ("committed")
            /\
            p2 = (TRUE)
            /\
            tx = ({[c |-> "cpu", a |-> <<"Y", "a1">>, pol |-> "new"], [c |-> "dma", a |-> <<"X", "a1">>, pol |-> "old"]})
            /\
            cfg = ([cpu |-> "new", dma |-> "new"])
            /\
            crashed = (FALSE)
    )))
----

_init ==
    /\ cfg = _TETrace[1].cfg
    /\ crashed = _TETrace[1].crashed
    /\ p2 = _TETrace[1].p2
    /\ tx = _TETrace[1].tx
    /\ phase = _TETrace[1].phase
----

_next ==
    /\ \E i,j \in DOMAIN _TETrace:
        /\ \/ /\ j = i + 1
              /\ i = TLCGet("level")
           \/ /\ i = _TTraceLassoEnd
              /\ j = _TTraceLassoStart
        /\ cfg  = _TETrace[i].cfg
        /\ cfg' = _TETrace[j].cfg
        /\ crashed  = _TETrace[i].crashed
        /\ crashed' = _TETrace[j].crashed
        /\ p2  = _TETrace[i].p2
        /\ p2' = _TETrace[j].p2
        /\ tx  = _TETrace[i].tx
        /\ tx' = _TETrace[j].tx
        /\ phase  = _TETrace[i].phase
        /\ phase' = _TETrace[j].phase

\* Uncomment the ASSUME below to write the states of the error trace
\* to the given file in Json format. Note that you can pass any tuple
\* to `JsonSerialize`. For example, a sub-sequence of _TETrace.
    \* ASSUME
    \*     LET J == INSTANCE Json
    \*         IN J!JsonSerialize("RVTAP_TTrace_1796825630.json", _TETrace)


_view ==
    <<cfg, crashed, p2, tx, phase, IF TLCGet("level") = _TTraceLassoEnd + 1 THEN _TTraceLassoStart ELSE TLCGet("level")>>
=============================================================================

 Note that you can extract this module `RVTAP_TEExpression`
  to a dedicated file to reuse `expression` (the module in the 
  dedicated `RVTAP_TEExpression.tla` file takes precedence 
  over the module `RVTAP_TEExpression` below).

---- MODULE RVTAP_TEExpression ----
EXTENDS Sequences, TLCExt, RVTAP, Toolbox, Naturals, TLC, RVTAP_TEConstants

expression == 
    [
        \* To hide variables of the `RVTAP` spec from the error trace,
        \* remove the variables below.  The trace will be written in the order
        \* of the fields of this record.
        cfg |-> cfg
        ,crashed |-> crashed
        ,p2 |-> p2
        ,tx |-> tx
        ,phase |-> phase
        
        \* Put additional constant-, state-, and action-level expressions here:
        \* ,_stateNumber |-> _TEPosition
        \* ,_cfgUnchanged |-> cfg = cfg'
        
        \* Format the `cfg` variable as Json value.
        \* ,_cfgJson |->
        \*     LET J == INSTANCE Json
        \*     IN J!ToJson(cfg)
        
        \* Lastly, you may build expressions over arbitrary sets of states by
        \* leveraging the _TETrace operator.  For example, this is how to
        \* count the number of times a spec variable changed up to the current
        \* state in the trace.
        \* ,_cfgModCount |->
        \*     LET F[s \in DOMAIN _TETrace] ==
        \*         IF s = 1 THEN 0
        \*         ELSE IF _TETrace[s].cfg # _TETrace[s-1].cfg
        \*             THEN 1 + F[s-1] ELSE F[s-1]
        \*     IN F[_TEPosition - 1]
    ]

=============================================================================



Parsing and semantic processing can take forever if the trace below is long.
 In this case, it is advised to uncomment the module below to deserialize the
 trace from a generated binary file.

\*
\*---- MODULE RVTAP_TETrace ----
\*EXTENDS IOUtils, RVTAP, TLC, RVTAP_TEConstants
\*
\*trace == IODeserialize("RVTAP_TTrace_1796825630.bin", TRUE)
\*
\*=============================================================================
\*

---- MODULE RVTAP_TETrace ----
EXTENDS RVTAP, TLC, RVTAP_TEConstants

trace == 
    <<
    ([phase |-> "idle",p2 |-> FALSE,tx |-> {},cfg |-> [cpu |-> "old", dma |-> "old"],crashed |-> FALSE]),
    ([phase |-> "prepared",p2 |-> FALSE,tx |-> {},cfg |-> [cpu |-> "old", dma |-> "old"],crashed |-> FALSE]),
    ([phase |-> "prepared",p2 |-> FALSE,tx |-> {[c |-> "dma", a |-> <<"X", "a1">>, pol |-> "old"]},cfg |-> [cpu |-> "old", dma |-> "old"],crashed |-> FALSE]),
    ([phase |-> "validated",p2 |-> FALSE,tx |-> {[c |-> "dma", a |-> <<"X", "a1">>, pol |-> "old"]},cfg |-> [cpu |-> "old", dma |-> "old"],crashed |-> FALSE]),
    ([phase |-> "reserved",p2 |-> FALSE,tx |-> {[c |-> "dma", a |-> <<"X", "a1">>, pol |-> "old"]},cfg |-> [cpu |-> "old", dma |-> "old"],crashed |-> FALSE]),
    ([phase |-> "p2",p2 |-> TRUE,tx |-> {[c |-> "dma", a |-> <<"X", "a1">>, pol |-> "old"]},cfg |-> [cpu |-> "old", dma |-> "old"],crashed |-> FALSE]),
    ([phase |-> "p2",p2 |-> TRUE,tx |-> {[c |-> "dma", a |-> <<"X", "a1">>, pol |-> "old"]},cfg |-> [cpu |-> "new", dma |-> "old"],crashed |-> FALSE]),
    ([phase |-> "p2",p2 |-> TRUE,tx |-> {[c |-> "cpu", a |-> <<"Y", "a1">>, pol |-> "new"], [c |-> "dma", a |-> <<"X", "a1">>, pol |-> "old"]},cfg |-> [cpu |-> "new", dma |-> "old"],crashed |-> FALSE]),
    ([phase |-> "p2",p2 |-> TRUE,tx |-> {[c |-> "cpu", a |-> <<"Y", "a1">>, pol |-> "new"], [c |-> "dma", a |-> <<"X", "a1">>, pol |-> "old"]},cfg |-> [cpu |-> "new", dma |-> "new"],crashed |-> FALSE]),
    ([phase |-> "committed",p2 |-> TRUE,tx |-> {[c |-> "cpu", a |-> <<"Y", "a1">>, pol |-> "new"], [c |-> "dma", a |-> <<"X", "a1">>, pol |-> "old"]},cfg |-> [cpu |-> "new", dma |-> "new"],crashed |-> FALSE]),
    ([phase |-> "committed",p2 |-> TRUE,tx |-> {[c |-> "dma", a |-> <<"X", "a1">>, pol |-> "old"]},cfg |-> [cpu |-> "new", dma |-> "new"],crashed |-> FALSE])
    >>
----


=============================================================================

---- MODULE RVTAP_TEConstants ----
EXTENDS RVTAP

CONSTANTS _TTraceLassoStart, _TTraceLassoEnd

=============================================================================

---- CONFIG RVTAP_TTrace_1796825630 ----
CONSTANTS
    Ctrl = { "cpu" , "dma" }
    MaxTx = 2
    CRASH = FALSE
    URGENT = FALSE
    MODE = "naive"
_TTraceLassoStart = 10
_TTraceLassoEnd = 11

PROPERTY
    _prop

CHECK_DEADLOCK
    \* CHECK_DEADLOCK off because of PROPERTY or INVARIANT above.
    FALSE

INIT
    _init

NEXT
    _next

VIEW
    _view

CONSTANT
    _TETrace <- _trace

ALIAS
    _expression
=============================================================================
\* Generated on Wed Dec 09 15:13:52 CET 2026
---- MODULE TapRvwmo_TTrace_1796856404 ----
EXTENDS Sequences, TLCExt, Toolbox, Naturals, TLC, TapRvwmo

_expression ==
    LET TapRvwmo_TEExpression == INSTANCE TapRvwmo_TEExpression
    IN TapRvwmo_TEExpression!expression
----

_trace ==
    LET TapRvwmo_TETrace == INSTANCE TapRvwmo_TETrace
    IN TapRvwmo_TETrace!trace
----

_inv ==
    ~(
        TLCGet("level") = Len(_TETrace)
        /\
        hread = (0)
        /\
        hld = (TRUE)
        /\
        buf = (1)
        /\
        cst = ("done")
        /\
        pread = ("NEW")
        /\
        started = (TRUE)
        /\
        hpc = (5)
        /\
        issued = (1)
        /\
        table = ("NEW")
        /\
        inflight = (0)
        /\
        sb = (<<>>)
    )
----

_init ==
    /\ hread = _TETrace[1].hread
    /\ inflight = _TETrace[1].inflight
    /\ sb = _TETrace[1].sb
    /\ hld = _TETrace[1].hld
    /\ started = _TETrace[1].started
    /\ cst = _TETrace[1].cst
    /\ table = _TETrace[1].table
    /\ pread = _TETrace[1].pread
    /\ buf = _TETrace[1].buf
    /\ issued = _TETrace[1].issued
    /\ hpc = _TETrace[1].hpc
----

_next ==
    /\ \E i,j \in DOMAIN _TETrace:
        /\ \/ /\ j = i + 1
              /\ i = TLCGet("level")
        /\ hread  = _TETrace[i].hread
        /\ hread' = _TETrace[j].hread
        /\ inflight  = _TETrace[i].inflight
        /\ inflight' = _TETrace[j].inflight
        /\ sb  = _TETrace[i].sb
        /\ sb' = _TETrace[j].sb
        /\ hld  = _TETrace[i].hld
        /\ hld' = _TETrace[j].hld
        /\ started  = _TETrace[i].started
        /\ started' = _TETrace[j].started
        /\ cst  = _TETrace[i].cst
        /\ cst' = _TETrace[j].cst
        /\ table  = _TETrace[i].table
        /\ table' = _TETrace[j].table
        /\ pread  = _TETrace[i].pread
        /\ pread' = _TETrace[j].pread
        /\ buf  = _TETrace[i].buf
        /\ buf' = _TETrace[j].buf
        /\ issued  = _TETrace[i].issued
        /\ issued' = _TETrace[j].issued
        /\ hpc  = _TETrace[i].hpc
        /\ hpc' = _TETrace[j].hpc

\* Uncomment the ASSUME below to write the states of the error trace
\* to the given file in Json format. Note that you can pass any tuple
\* to `JsonSerialize`. For example, a sub-sequence of _TETrace.
    \* ASSUME
    \*     LET J == INSTANCE Json
    \*         IN J!JsonSerialize("TapRvwmo_TTrace_1796856404.json", _TETrace)

=============================================================================

 Note that you can extract this module `TapRvwmo_TEExpression`
  to a dedicated file to reuse `expression` (the module in the 
  dedicated `TapRvwmo_TEExpression.tla` file takes precedence 
  over the module `TapRvwmo_TEExpression` below).

---- MODULE TapRvwmo_TEExpression ----
EXTENDS Sequences, TLCExt, Toolbox, Naturals, TLC, TapRvwmo

expression == 
    [
        \* To hide variables of the `TapRvwmo` spec from the error trace,
        \* remove the variables below.  The trace will be written in the order
        \* of the fields of this record.
        hread |-> hread
        ,inflight |-> inflight
        ,sb |-> sb
        ,hld |-> hld
        ,started |-> started
        ,cst |-> cst
        ,table |-> table
        ,pread |-> pread
        ,buf |-> buf
        ,issued |-> issued
        ,hpc |-> hpc
        
        \* Put additional constant-, state-, and action-level expressions here:
        \* ,_stateNumber |-> _TEPosition
        \* ,_hreadUnchanged |-> hread = hread'
        
        \* Format the `hread` variable as Json value.
        \* ,_hreadJson |->
        \*     LET J == INSTANCE Json
        \*     IN J!ToJson(hread)
        
        \* Lastly, you may build expressions over arbitrary sets of states by
        \* leveraging the _TETrace operator.  For example, this is how to
        \* count the number of times a spec variable changed up to the current
        \* state in the trace.
        \* ,_hreadModCount |->
        \*     LET F[s \in DOMAIN _TETrace] ==
        \*         IF s = 1 THEN 0
        \*         ELSE IF _TETrace[s].hread # _TETrace[s-1].hread
        \*             THEN 1 + F[s-1] ELSE F[s-1]
        \*     IN F[_TEPosition - 1]
    ]

=============================================================================



Parsing and semantic processing can take forever if the trace below is long.
 In this case, it is advised to uncomment the module below to deserialize the
 trace from a generated binary file.

\*
\*---- MODULE TapRvwmo_TETrace ----
\*EXTENDS IOUtils, TLC, TapRvwmo
\*
\*trace == IODeserialize("TapRvwmo_TTrace_1796856404.bin", TRUE)
\*
\*=============================================================================
\*

---- MODULE TapRvwmo_TETrace ----
EXTENDS TLC, TapRvwmo

trace == 
    <<
    ([hread |-> 0,hld |-> FALSE,buf |-> 0,cst |-> "idle",pread |-> "none",started |-> FALSE,hpc |-> 1,issued |-> 0,table |-> "OLD",inflight |-> 0,sb |-> <<>>]),
    ([hread |-> 0,hld |-> FALSE,buf |-> 0,cst |-> "idle",pread |-> "none",started |-> FALSE,hpc |-> 1,issued |-> 1,table |-> "OLD",inflight |-> 1,sb |-> <<>>]),
    ([hread |-> 0,hld |-> FALSE,buf |-> 0,cst |-> "idle",pread |-> "none",started |-> FALSE,hpc |-> 2,issued |-> 1,table |-> "OLD",inflight |-> 1,sb |-> <<"NEW">>]),
    ([hread |-> 0,hld |-> FALSE,buf |-> 0,cst |-> "idle",pread |-> "none",started |-> FALSE,hpc |-> 2,issued |-> 1,table |-> "NEW",inflight |-> 1,sb |-> <<>>]),
    ([hread |-> 0,hld |-> FALSE,buf |-> 0,cst |-> "idle",pread |-> "none",started |-> TRUE,hpc |-> 3,issued |-> 1,table |-> "NEW",inflight |-> 1,sb |-> <<>>]),
    ([hread |-> 0,hld |-> TRUE,buf |-> 0,cst |-> "idle",pread |-> "none",started |-> TRUE,hpc |-> 3,issued |-> 1,table |-> "NEW",inflight |-> 1,sb |-> <<>>]),
    ([hread |-> 0,hld |-> TRUE,buf |-> 0,cst |-> "p1",pread |-> "none",started |-> TRUE,hpc |-> 3,issued |-> 1,table |-> "NEW",inflight |-> 1,sb |-> <<>>]),
    ([hread |-> 0,hld |-> TRUE,buf |-> 0,cst |-> "drain",pread |-> "NEW",started |-> TRUE,hpc |-> 3,issued |-> 1,table |-> "NEW",inflight |-> 1,sb |-> <<>>]),
    ([hread |-> 0,hld |-> TRUE,buf |-> 1,cst |-> "drain",pread |-> "NEW",started |-> TRUE,hpc |-> 3,issued |-> 1,table |-> "NEW",inflight |-> 0,sb |-> <<>>]),
    ([hread |-> 0,hld |-> TRUE,buf |-> 1,cst |-> "done",pread |-> "NEW",started |-> TRUE,hpc |-> 3,issued |-> 1,table |-> "NEW",inflight |-> 0,sb |-> <<>>]),
    ([hread |-> 0,hld |-> TRUE,buf |-> 1,cst |-> "done",pread |-> "NEW",started |-> TRUE,hpc |-> 4,issued |-> 1,table |-> "NEW",inflight |-> 0,sb |-> <<>>]),
    ([hread |-> 0,hld |-> TRUE,buf |-> 1,cst |-> "done",pread |-> "NEW",started |-> TRUE,hpc |-> 5,issued |-> 1,table |-> "NEW",inflight |-> 0,sb |-> <<>>])
    >>
----


=============================================================================

---- CONFIG TapRvwmo_TTrace_1796856404 ----
CONSTANTS
    FenceWO = TRUE
    FenceIR = FALSE
    MaxOld = 3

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
\* Generated on Wed Dec 09 23:46:45 CET 2026
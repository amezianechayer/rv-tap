---- MODULE RVTAP_time_TTrace_1796830124 ----
EXTENDS Sequences, TLCExt, Toolbox, Naturals, TLC, RVTAP_time

_expression ==
    LET RVTAP_time_TEExpression == INSTANCE RVTAP_time_TEExpression
    IN RVTAP_time_TEExpression!expression
----

_trace ==
    LET RVTAP_time_TETrace == INSTANCE RVTAP_time_TETrace
    IN RVTAP_time_TETrace!trace
----

_inv ==
    ~(
        TLCGet("level") = Len(_TETrace)
        /\
        stage = (<<"idle", "done">>)
        /\
        zgap = (4)
        /\
        left = (<<0, 0>>)
        /\
        zneed = (FALSE)
        /\
        rrz = (FALSE)
        /\
        zage = (11)
    )
----

_init ==
    /\ zage = _TETrace[1].zage
    /\ zneed = _TETrace[1].zneed
    /\ zgap = _TETrace[1].zgap
    /\ left = _TETrace[1].left
    /\ rrz = _TETrace[1].rrz
    /\ stage = _TETrace[1].stage
----

_next ==
    /\ \E i,j \in DOMAIN _TETrace:
        /\ \/ /\ j = i + 1
              /\ i = TLCGet("level")
        /\ zage  = _TETrace[i].zage
        /\ zage' = _TETrace[j].zage
        /\ zneed  = _TETrace[i].zneed
        /\ zneed' = _TETrace[j].zneed
        /\ zgap  = _TETrace[i].zgap
        /\ zgap' = _TETrace[j].zgap
        /\ left  = _TETrace[i].left
        /\ left' = _TETrace[j].left
        /\ rrz  = _TETrace[i].rrz
        /\ rrz' = _TETrace[j].rrz
        /\ stage  = _TETrace[i].stage
        /\ stage' = _TETrace[j].stage

\* Uncomment the ASSUME below to write the states of the error trace
\* to the given file in Json format. Note that you can pass any tuple
\* to `JsonSerialize`. For example, a sub-sequence of _TETrace.
    \* ASSUME
    \*     LET J == INSTANCE Json
    \*         IN J!JsonSerialize("RVTAP_time_TTrace_1796830124.json", _TETrace)

=============================================================================

 Note that you can extract this module `RVTAP_time_TEExpression`
  to a dedicated file to reuse `expression` (the module in the 
  dedicated `RVTAP_time_TEExpression.tla` file takes precedence 
  over the module `RVTAP_time_TEExpression` below).

---- MODULE RVTAP_time_TEExpression ----
EXTENDS Sequences, TLCExt, Toolbox, Naturals, TLC, RVTAP_time

expression == 
    [
        \* To hide variables of the `RVTAP_time` spec from the error trace,
        \* remove the variables below.  The trace will be written in the order
        \* of the fields of this record.
        zage |-> zage
        ,zneed |-> zneed
        ,zgap |-> zgap
        ,left |-> left
        ,rrz |-> rrz
        ,stage |-> stage
        
        \* Put additional constant-, state-, and action-level expressions here:
        \* ,_stateNumber |-> _TEPosition
        \* ,_zageUnchanged |-> zage = zage'
        
        \* Format the `zage` variable as Json value.
        \* ,_zageJson |->
        \*     LET J == INSTANCE Json
        \*     IN J!ToJson(zage)
        
        \* Lastly, you may build expressions over arbitrary sets of states by
        \* leveraging the _TETrace operator.  For example, this is how to
        \* count the number of times a spec variable changed up to the current
        \* state in the trace.
        \* ,_zageModCount |->
        \*     LET F[s \in DOMAIN _TETrace] ==
        \*         IF s = 1 THEN 0
        \*         ELSE IF _TETrace[s].zage # _TETrace[s-1].zage
        \*             THEN 1 + F[s-1] ELSE F[s-1]
        \*     IN F[_TEPosition - 1]
    ]

=============================================================================



Parsing and semantic processing can take forever if the trace below is long.
 In this case, it is advised to uncomment the module below to deserialize the
 trace from a generated binary file.

\*
\*---- MODULE RVTAP_time_TETrace ----
\*EXTENDS IOUtils, TLC, RVTAP_time
\*
\*trace == IODeserialize("RVTAP_time_TTrace_1796830124.bin", TRUE)
\*
\*=============================================================================
\*

---- MODULE RVTAP_time_TETrace ----
EXTENDS TLC, RVTAP_time

trace == 
    <<
    ([stage |-> <<"idle", "idle">>,zgap |-> 4,left |-> <<0, 0>>,zneed |-> FALSE,rrz |-> TRUE,zage |-> 12]),
    ([stage |-> <<"prep", "idle">>,zgap |-> 0,left |-> <<3, 0>>,zneed |-> TRUE,rrz |-> TRUE,zage |-> 0]),
    ([stage |-> <<"prep", "idle">>,zgap |-> 1,left |-> <<2, 0>>,zneed |-> TRUE,rrz |-> FALSE,zage |-> 1]),
    ([stage |-> <<"prep", "idle">>,zgap |-> 2,left |-> <<1, 0>>,zneed |-> TRUE,rrz |-> TRUE,zage |-> 2]),
    ([stage |-> <<"sw", "idle">>,zgap |-> 3,left |-> <<4, 0>>,zneed |-> TRUE,rrz |-> FALSE,zage |-> 3]),
    ([stage |-> <<"sw", "prep">>,zgap |-> 4,left |-> <<3, 3>>,zneed |-> FALSE,rrz |-> FALSE,zage |-> 4]),
    ([stage |-> <<"sw", "prep">>,zgap |-> 4,left |-> <<2, 2>>,zneed |-> FALSE,rrz |-> FALSE,zage |-> 5]),
    ([stage |-> <<"sw", "prep">>,zgap |-> 4,left |-> <<1, 1>>,zneed |-> FALSE,rrz |-> FALSE,zage |-> 6]),
    ([stage |-> <<"done", "sw">>,zgap |-> 4,left |-> <<0, 4>>,zneed |-> FALSE,rrz |-> FALSE,zage |-> 7]),
    ([stage |-> <<"idle", "sw">>,zgap |-> 4,left |-> <<0, 3>>,zneed |-> FALSE,rrz |-> FALSE,zage |-> 8]),
    ([stage |-> <<"idle", "sw">>,zgap |-> 4,left |-> <<0, 2>>,zneed |-> FALSE,rrz |-> FALSE,zage |-> 9]),
    ([stage |-> <<"idle", "sw">>,zgap |-> 4,left |-> <<0, 1>>,zneed |-> FALSE,rrz |-> FALSE,zage |-> 10]),
    ([stage |-> <<"idle", "done">>,zgap |-> 4,left |-> <<0, 0>>,zneed |-> FALSE,rrz |-> FALSE,zage |-> 11])
    >>
----


=============================================================================

---- CONFIG RVTAP_time_TTrace_1796830124 ----
CONSTANTS
    NT = 2
    K = 3
    D = 4
    W = 4
    SUSP = "global"
    ARB = "txfirst"
    SPLIT = FALSE
    REPEAT = TRUE
    BZ = 10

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
\* Generated on Wed Dec 09 16:28:47 CET 2026
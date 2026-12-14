---- MODULE RVTAP2_TTrace_1796829215 ----
EXTENDS Sequences, TLCExt, RVTAP2, Toolbox, Naturals, TLC

_expression ==
    LET RVTAP2_TEExpression == INSTANCE RVTAP2_TEExpression
    IN RVTAP2_TEExpression!expression
----

_trace ==
    LET RVTAP2_TETrace == INSTANCE RVTAP2_TETrace
    IN RVTAP2_TETrace!trace
----

_inv ==
    ~(
        TLCGet("level") = Len(_TETrace)
        /\
        st = ([T1 |-> "p2", T2 |-> "p2"])
        /\
        perm = ([c1 |-> {<<"Z", "a1">>, <<"Z", "a2">>}, c2 |-> {<<"Y", "a1">>, <<"Z", "a2">>}])
        /\
        tx = ({})
        /\
        viol = ({})
        /\
        crashed = (FALSE)
        /\
        nid = (0)
        /\
        failed = ({})
        /\
        lev = ([T1 |-> [c1 |-> 1, c2 |-> 2], T2 |-> [c1 |-> 2, c2 |-> 1]])
        /\
        revoked = ({})
    )
----

_init ==
    /\ viol = _TETrace[1].viol
    /\ lev = _TETrace[1].lev
    /\ st = _TETrace[1].st
    /\ perm = _TETrace[1].perm
    /\ revoked = _TETrace[1].revoked
    /\ crashed = _TETrace[1].crashed
    /\ tx = _TETrace[1].tx
    /\ failed = _TETrace[1].failed
    /\ nid = _TETrace[1].nid
----

_next ==
    /\ \E i,j \in DOMAIN _TETrace:
        /\ \/ /\ j = i + 1
              /\ i = TLCGet("level")
        /\ viol  = _TETrace[i].viol
        /\ viol' = _TETrace[j].viol
        /\ lev  = _TETrace[i].lev
        /\ lev' = _TETrace[j].lev
        /\ st  = _TETrace[i].st
        /\ st' = _TETrace[j].st
        /\ perm  = _TETrace[i].perm
        /\ perm' = _TETrace[j].perm
        /\ revoked  = _TETrace[i].revoked
        /\ revoked' = _TETrace[j].revoked
        /\ crashed  = _TETrace[i].crashed
        /\ crashed' = _TETrace[j].crashed
        /\ tx  = _TETrace[i].tx
        /\ tx' = _TETrace[j].tx
        /\ failed  = _TETrace[i].failed
        /\ failed' = _TETrace[j].failed
        /\ nid  = _TETrace[i].nid
        /\ nid' = _TETrace[j].nid

\* Uncomment the ASSUME below to write the states of the error trace
\* to the given file in Json format. Note that you can pass any tuple
\* to `JsonSerialize`. For example, a sub-sequence of _TETrace.
    \* ASSUME
    \*     LET J == INSTANCE Json
    \*         IN J!JsonSerialize("RVTAP2_TTrace_1796829215.json", _TETrace)

=============================================================================

 Note that you can extract this module `RVTAP2_TEExpression`
  to a dedicated file to reuse `expression` (the module in the 
  dedicated `RVTAP2_TEExpression.tla` file takes precedence 
  over the module `RVTAP2_TEExpression` below).

---- MODULE RVTAP2_TEExpression ----
EXTENDS Sequences, TLCExt, RVTAP2, Toolbox, Naturals, TLC

expression == 
    [
        \* To hide variables of the `RVTAP2` spec from the error trace,
        \* remove the variables below.  The trace will be written in the order
        \* of the fields of this record.
        viol |-> viol
        ,lev |-> lev
        ,st |-> st
        ,perm |-> perm
        ,revoked |-> revoked
        ,crashed |-> crashed
        ,tx |-> tx
        ,failed |-> failed
        ,nid |-> nid
        
        \* Put additional constant-, state-, and action-level expressions here:
        \* ,_stateNumber |-> _TEPosition
        \* ,_violUnchanged |-> viol = viol'
        
        \* Format the `viol` variable as Json value.
        \* ,_violJson |->
        \*     LET J == INSTANCE Json
        \*     IN J!ToJson(viol)
        
        \* Lastly, you may build expressions over arbitrary sets of states by
        \* leveraging the _TETrace operator.  For example, this is how to
        \* count the number of times a spec variable changed up to the current
        \* state in the trace.
        \* ,_violModCount |->
        \*     LET F[s \in DOMAIN _TETrace] ==
        \*         IF s = 1 THEN 0
        \*         ELSE IF _TETrace[s].viol # _TETrace[s-1].viol
        \*             THEN 1 + F[s-1] ELSE F[s-1]
        \*     IN F[_TEPosition - 1]
    ]

=============================================================================



Parsing and semantic processing can take forever if the trace below is long.
 In this case, it is advised to uncomment the module below to deserialize the
 trace from a generated binary file.

\*
\*---- MODULE RVTAP2_TETrace ----
\*EXTENDS IOUtils, RVTAP2, TLC
\*
\*trace == IODeserialize("RVTAP2_TTrace_1796829215.bin", TRUE)
\*
\*=============================================================================
\*

---- MODULE RVTAP2_TETrace ----
EXTENDS RVTAP2, TLC

trace == 
    <<
    ([st |-> [T1 |-> "idle", T2 |-> "idle"],perm |-> [c1 |-> {<<"X", "a1">>, <<"Z", "a2">>}, c2 |-> {<<"X", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 0, c2 |-> 0], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "idle", T2 |-> "prep"],perm |-> [c1 |-> {<<"X", "a1">>, <<"Z", "a2">>}, c2 |-> {<<"X", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 0, c2 |-> 0], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "prep", T2 |-> "prep"],perm |-> [c1 |-> {<<"X", "a1">>, <<"Z", "a2">>}, c2 |-> {<<"X", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 0, c2 |-> 0], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "val", T2 |-> "prep"],perm |-> [c1 |-> {<<"X", "a1">>, <<"Z", "a2">>}, c2 |-> {<<"X", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 0, c2 |-> 0], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "res", T2 |-> "prep"],perm |-> [c1 |-> {<<"X", "a1">>, <<"Z", "a2">>}, c2 |-> {<<"X", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 0, c2 |-> 0], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "res", T2 |-> "val"],perm |-> [c1 |-> {<<"X", "a1">>, <<"Z", "a2">>}, c2 |-> {<<"X", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 0, c2 |-> 0], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "p1", T2 |-> "val"],perm |-> [c1 |-> {<<"X", "a1">>, <<"Z", "a2">>}, c2 |-> {<<"X", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 0, c2 |-> 0], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "p1", T2 |-> "val"],perm |-> [c1 |-> {<<"Z", "a2">>}, c2 |-> {<<"X", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 0], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "p1", T2 |-> "val"],perm |-> [c1 |-> {<<"Z", "a2">>}, c2 |-> {<<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 1], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "drain", T2 |-> "val"],perm |-> [c1 |-> {<<"Z", "a2">>}, c2 |-> {<<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 1], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "p2", T2 |-> "val"],perm |-> [c1 |-> {<<"Z", "a2">>}, c2 |-> {<<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 1], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "p2", T2 |-> "val"],perm |-> [c1 |-> {<<"Z", "a2">>}, c2 |-> {<<"Y", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 2], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "p2", T2 |-> "res"],perm |-> [c1 |-> {<<"Z", "a2">>}, c2 |-> {<<"Y", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 2], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "p2", T2 |-> "p1"],perm |-> [c1 |-> {<<"Z", "a2">>}, c2 |-> {<<"Y", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 2], T2 |-> [c1 |-> 0, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "p2", T2 |-> "p1"],perm |-> [c1 |-> {<<"Z", "a2">>}, c2 |-> {<<"Y", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 2], T2 |-> [c1 |-> 1, c2 |-> 0]],revoked |-> {}]),
    ([st |-> [T1 |-> "p2", T2 |-> "p1"],perm |-> [c1 |-> {<<"Z", "a2">>}, c2 |-> {<<"Y", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 2], T2 |-> [c1 |-> 1, c2 |-> 1]],revoked |-> {}]),
    ([st |-> [T1 |-> "p2", T2 |-> "drain"],perm |-> [c1 |-> {<<"Z", "a2">>}, c2 |-> {<<"Y", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 2], T2 |-> [c1 |-> 1, c2 |-> 1]],revoked |-> {}]),
    ([st |-> [T1 |-> "p2", T2 |-> "p2"],perm |-> [c1 |-> {<<"Z", "a2">>}, c2 |-> {<<"Y", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 2], T2 |-> [c1 |-> 1, c2 |-> 1]],revoked |-> {}]),
    ([st |-> [T1 |-> "p2", T2 |-> "p2"],perm |-> [c1 |-> {<<"Z", "a1">>, <<"Z", "a2">>}, c2 |-> {<<"Y", "a1">>, <<"Z", "a2">>}],tx |-> {},viol |-> {},crashed |-> FALSE,nid |-> 0,failed |-> {},lev |-> [T1 |-> [c1 |-> 1, c2 |-> 2], T2 |-> [c1 |-> 2, c2 |-> 1]],revoked |-> {}])
    >>
----


=============================================================================

---- CONFIG RVTAP2_TTrace_1796829215 ----
CONSTANTS
    Ctrl = { "c1" , "c2" }
    MODE = "inter"
    CONFLICT = TRUE
    NOLOCK = TRUE
    URGENT = FALSE
    BUGGY_URG = FALSE
    FAIL = "none"
    CRASH = FALSE
    RECOVER = FALSE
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
\* Generated on Wed Dec 09 16:13:40 CET 2026
#!/usr/bin/env python3
"""RV-TAP v0.3 coordinator mutation campaign. Each mutant removes one rule of the coordinator;
the testbench (N=4, seeds 1..3) must report FAIL on at least one seed. Usage:
  python3 mutate_coord.py [objdir]"""
import os, re, subprocess, sys
OBJ = sys.argv[1] if len(sys.argv) > 1 else '/tmp/rvtap_mut'
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = open(os.path.join(HERE, 'rvtap_coord.sv')).read()
MUTANTS = [
  ('ACKLVL', 'acknowledgement not checked against the level register',
   'assign ackm = cmd_ack & lvl_ok;', 'assign ackm = cmd_ack;'),
  ('RECOVER', 'recovery restarts phase 2 even when no participant is at level 2',
   "if (|level_is(2'd2)) begin", "if (|level_is(2'd2) || |level_is(2'd1)) begin"),
  ('ROLLBACK', 'no roll-back when a participant failed at level 0',
   'if (|(failed & failed_at0)) begin', "if (1'b0) begin"),
  ('P1WAIT', 'phase 1 ends on the first acknowledgement instead of all',
   'end else if (&(acked | ackm | failed)) st <= DRAIN;', 'end else if (|(acked | ackm)) st <= DRAIN;'),
  ('DRAIN', 'drain skipped (phase 2 right after phase 1)',
   'DRAIN: if (&drained) begin', "DRAIN: if (1'b1) begin"),
  ('DRAINFAIL', 'drain does not wait for failed participants (first version)',
   'DRAIN: if (&drained) begin', 'DRAIN: if (&(drained | failed)) begin'),
  ('CLEAR', 'commands to failed participants not withdrawn at the end (first version)',
   "done_ok <= 1'b1; cmd_valid <= '0; end", "done_ok <= 1'b1; end"),
  ('REJOIN', 'no resynchronization command to a participant that rejoins',
   "if (rejoin[i]) begin cmd_valid[i] <= 1'b1; acked[i] <= 1'b0; end", "if (1'b0) begin end"),
  ('STARTWAIT', 'start accepted while a command is outstanding',
   "IDLE: if (start && (cmd_valid & ~failed) == '0) begin", "IDLE: if (start) begin"),
]
os.makedirs(OBJ, exist_ok=True)
caught = 0
for name, what, a, b in MUTANTS:
    if SRC.count(a) != 1:
        print(f'{name}: NOT APPLIED (pattern count {SRC.count(a)})'); continue
    d = os.path.join(OBJ, name); os.makedirs(d, exist_ok=True)
    open(os.path.join(d, 'rvtap_coord.sv'), 'w').write(SRC.replace(a, b))
    r = subprocess.run(['verilator', '--binary', '--timing', '-Wno-fatal', '-Wno-WIDTH', '--top-module', 'tb_coord',
                        '-Mdir', os.path.join(d, 'obj'), os.path.join(HERE, 'tb_coord.sv'), os.path.join(d, 'rvtap_coord.sv')],
                       capture_output=True, text=True)
    if r.returncode:
        print(f'{name}: BUILD FAILED'); continue
    res = []
    for seed in (1, 2, 3):
        o = subprocess.run([os.path.join(d, 'obj', 'Vtb_coord'), f'+verilator+seed+{seed}'], capture_output=True, text=True, timeout=600).stdout
        v = re.search(r'violations: (.*)', o); ok = 'PASS' in o.splitlines()[-2:] or o.strip().endswith('PASS')
        hang = 'does not end' in o
        res.append((seed, 'PASS' if ok else 'FAIL', v.group(1) if v else '', hang))
    killed = any(x[1] == 'FAIL' for x in res)
    caught += killed
    print(f'{name}: {"CAUGHT" if killed else "SURVIVED"} - {what}')
    for seed, st, v, hang in res:
        print(f'   seed {seed}: {st}{" (hang)" if hang else ""}; {v}')
print(f'caught {caught} / {len(MUTANTS)}')

import sys
import unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"sim"))
from rvtap_sim3 import Sim, Txn

def txn(tid, *scope):
    return Txn(tid, frozenset(scope), frozenset(), frozenset(), 0)

class ProgressTests(unittest.TestCase):
    def test_fifo_conflicts_and_parallel_disjoint(self):
        for proto in ("inter", "tags"):
            sim = Sim(proto, ntx=0, cycles=3000)
            sim.txns = [txn(0,"r0"), txn(1,"r0","r1"), txn(2,"r1"), txn(3,"r2")]
            sim.step_coord(0)
            self.assertEqual(sim.locks, {"r0":0,"r2":3})
            sim.run()
            self.assertEqual([t.phase for t in sim.txns], ["done"]*4)
            self.assertEqual(sim.locks, {})
            for older,newer in zip(sim.txns,sim.txns[1:3]):
                self.assertLessEqual(older.t_done,newer.t_commit)
            self.assertEqual(sim.txns[0].new, frozenset(p for p in sim.txns[1].old if p[1]=="r0"))
    def test_priority_independent_of_iteration_order(self):
        sim=Sim("inter",ntx=0)
        sim.txns=[txn(1,"r0"),txn(0,"r0")]
        sim.step_coord(0)
        self.assertEqual(sim.locks,{"r0":0})
        sim.cycles = 80
        sim.run()
        self.assertTrue(all(t.phase == "done" for t in sim.txns))
        self.assertIn(("X","r0"),sim.policy(sim.parts[0]))
    def test_future_waiter(self):
        sim=Sim("inter",ntx=0)
        t=txn(0,"r0"); t.t_req=5
        sim.txns=[t]
        sim.step_coord(4)
        self.assertEqual(t.phase,"wait")
        sim.step_coord(5)
        self.assertEqual(t.t_commit,5)

if __name__=="__main__":
    unittest.main(verbosity=2)

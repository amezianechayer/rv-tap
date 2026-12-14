"""Finite breadth-first exploration. Single request, two policy snapshots, one cutover.
The oracle evaluates a complete policy on the ORIGINAL request and physical effect.
Stage 0 = idle; 1 = translated; 2 = classified; 3 = authorized and posted; 4 = visible.
"""
from collections import deque
from dataclasses import dataclass, replace

@dataclass(frozen=True)
class S:
    new: bool=False
    trans_cache: int=-1
    class_cache: int=-1
    stage: int=0
    pa: int=-1
    domain: int=-1

def access(domain,pa):
    # Old homogeneous pair (0,0) is denied. New pair (1,1) is allowed.
    # Mixed (1,0) also passes MPT. The downstream region check accepts both addresses.
    return domain==1 and pa in (0,1)

def legal_effect(pa):
    return any(pa==epoch and access(epoch,pa) for epoch in (0,1))

def explore(mode):
    pending=deque([(S(),())]);seen=set();visible=set();violations=[]
    while pending:
        s,path=pending.popleft()
        if s in seen: continue
        seen.add(s)
        if s.stage==4:
            visible.add(s.pa)
            if not legal_effect(s.pa): violations.append(path)
        def step(action,**change):
            pending.append((replace(s,**change),path+(action,)))
        if not s.new and (mode=='no-pipeline-drain' or s.stage in (0,4)):
            step("publish new snapshot",new=True,
                 trans_cache=s.trans_cache if mode=='keep-translation' else -1,class_cache=-1)
        if s.stage==0:
            pa=s.trans_cache if s.trans_cache>=0 else int(s.new)
            step("translate original IOVA",stage=1,pa=pa,trans_cache=pa)
            if s.trans_cache<0:step("fill translation cache",trans_cache=int(s.new))
            if s.class_cache<0:step("fill classification cache",class_cache=int(s.new))
        if s.stage==1:
            dom=s.class_cache if s.class_cache>=0 else int(s.new)
            step("classify device",stage=2,domain=dom,class_cache=dom)
        if s.stage==2 and access(s.domain,s.pa):step("MPT then region grant",stage=3)
        if s.stage==2 and not access(s.domain,s.pa):step("deny and retire",stage=0,pa=-1,domain=-1)
        if s.stage==3:step("posted write becomes visible",stage=4)
    print(mode,len(seen),"states; visible addresses",sorted(visible),"first forbidden path",violations[:1])
    assert 1 in visible
    assert bool(violations)==(mode!='coherent')
if __name__=='__main__':
    for m in ['coherent','no-pipeline-drain','keep-translation']:explore(m)

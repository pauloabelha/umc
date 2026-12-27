"""Visible source-plan adjacency, with explicitly hypothetical edge identification.
No physical simulation, no automatic traversal through vertically mated supports.
Coordinates are twice the integer grid-edge coordinates (no float tolerance).
"""
from pathlib import Path
from collections import defaultdict, deque
import itertools, json
spec=json.loads(Path(__file__).with_name('fixture.json').read_text())
blocks={b['id']:b for b in spec['blocks']}
assert len(blocks)==len(spec['blocks'])
directions={'W':(-1,0),'E':(1,0),'N':(0,-1),'S':(0,1)}
def pos(node,face):
    b=blocks[node];col=2*(int(b['cell'][1:])-1)+1;row=2*(ord(b['cell'][0])-ord('A'))+1
    dx,dy=directions[face]
    return (col+dx,row+dy,b['tier'])
def connected(edges,start,stop=None):
    """Undirected adjacency only; F3 observation cut is not a no-return proof."""
    g=defaultdict(set)
    for a,b in edges:
        if stop not in (a,b):g[a].add(b);g[b].add(a)
    seen={start};queue=deque([start])
    while queue:
        for n in g[queue.popleft()]-seen:seen.add(n);queue.append(n)
    return seen
slots={(b['cell'],b['tier']) for b in blocks.values()}
assert len(slots)==len(blocks)
for lo,hi in spec['stack_mates']:
    assert blocks[lo]['cell']==blocks[hi]['cell']
    assert blocks[hi]['tier']==blocks[lo]['tier']+1
    assert blocks[lo]['axis']!=blocks[hi]['axis']
ports=[]
for rail in spec['rails']:
    a,b=rail['a'],rail['b']
    assert a[1] in blocks[a[0]]['axis'] and b[1] in blocks[b[0]]['axis']
    ports.extend((tuple(a),tuple(b)))
    u,v=pos(*a),pos(*b)
    d=tuple(y-x for x,y in zip(u,v))
    print(rail['id'],u,v,'delta (half-cells x,z, tier)',d)
assert len(set(ports))==len(ports)
edges=[(r['a'][0],r['b'][0]) for r in spec['rails']]
# Before F3 reconvergence, lower route is inaccessible from upper by documented
# rail edges alone; the lower release/transfer remains missing from the model.
start='A5.upper'; near='A3.lower'; far='D3.lower';cut='F3.lower'
for select in itertools.product((False,True),repeat=2):
    fake=[m for m,chosen in zip(spec['stack_mates'],select) if chosen]
    reach=connected(edges+fake,start,cut)
    assert far in reach
    assert (near in reach)==any(select)
    print('pretend support mates traverse',select,'near reachable',near in reach,'far reachable',far in reach)
# The full undirected graph shows why observation before reconvergence matters.
assert near in connected(edges,start)
# Layer projection produces the same spurious connection as both added joins.
flat=[(blocks[a]['cell'],blocks[b]['cell']) for a,b in edges]
assert 'A3' in connected(flat,'A5','F3')
assert pos('A3.lower','W')==(4,1,0)
assert pos('C1.lower','N')==(1,4,0)
assert pos('A3.upper','S')==(5,2,1)
assert pos('D3.lower','N')==(5,6,0)
print('pass: 10 distinct blocks, 7 rail adjacencies, 2 support-only edges excluded, all 4 projection controls')

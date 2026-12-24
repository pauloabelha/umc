"""Replace every many-way join by a tree of restoring S/L pads.

Every pad has at most two wires into S, both branch outlets go to L,
and the blind outlet leads toward the original destination.
"""
from collections import Counter, defaultdict
import gzip
import hashlib
import io
import json
from pathlib import Path
import sys

from switchboard import WRITER, GATES, board, geometry, run


def subdivide(src):
    wires = [list(t) for t in src['wires']]
    size = len(wires)
    region = []
    for pos, _, i, _ in src['blocks']:
        region[i:] = [pos]*(size-i)
    arrivals = defaultdict(list)
    for x, triple in enumerate(wires):
        for j, t in enumerate(triple):
            # Repeated terminal names stand for separate, local sockets.
            pos = region[t//2] if type(t) is int else region[x]
            arrivals[pos, t].append((x, j))
    for (pos, t), arcs in arrivals.items():
        while len(arcs) > 2:
            nxt = []
            for k in range(0, len(arcs)-1, 2):
                i = len(wires)
                region.append(pos)
                wires.append([2*i+1, 2*i+1, t])
                for x, j in arcs[k:k+2]:
                    wires[x][j] = 2*i
                nxt.append((i, 2))
            arcs = nxt + (arcs[-1:] if len(arcs) % 2 else [])
    # Restore linear block order. New blank pads follow old switches.
    order = sorted(range(len(region)), key=region.__getitem__)
    number = {old: new for new, old in enumerate(order)}

    def pin(p):
        return 2*number[p//2] + p % 2 if type(p) is int else p

    initial = src['initial'] + [0]*(len(wires)-size)
    net = dict(initial=[initial[i] for i in order],
               wires=[[pin(t) for t in wires[i]] for i in order],
               blocks=[[p, k, number[i], w] for p, k, i, w in src['blocks']],
               gates={g: pin(p) for g, p in src['gates'].items()},
               labels={str(pin(int(i))): label for i, label in src['labels'].items()})
    counts = Counter(t if type(t) is int else (region[order[x]], t)
                     for x, row in enumerate(net['wires']) for t in row)
    assert max(counts.values()) <= 2
    # Check every old outlet projects to its old destination and all
    # traversed new switches are restoring, private and acyclic.
    for i, row in enumerate(src['wires']):
        for j, t in enumerate(row):
            p = net['wires'][number[i]][j]
            seen = set()
            while p != pin(t):
                assert type(p) is int and not p % 2 and order[p//2] >= size
                assert p not in seen
                seen.add(p)
                zero, one, p2 = net['wires'][p//2]
                assert zero == one == p+1
                p = p2
    return net, order


def main(write):
    if not __debug__:
        raise RuntimeError('enable Python assertions')
    for plug in (False, True):
        src = board(WRITER, 2, plug=plug)
        net, order = subdivide(src)
        print('plug' if plug else 'sealed', geometry(net))
        for gate in GATES[:1] if plug else GATES:
            traces = [[], []]
            for k, graph in enumerate((src, net)):
                bits = graph['initial'][:]

                def observe(n, x, j, dest):
                    if k:
                        x = order[x]
                    if x < len(src['wires']):
                        traces[k].append((x, j))

                out, n = run(graph['wires'], bits, graph['gates'][gate], tap=observe)
                if not k:
                    expected = bits
                    terminal = out
                else:
                    assert out == terminal == ('WIN' if plug else 'z')
                    assert traces[0] == traces[1]
                    assert all(bits[i] == (expected[x] if x < len(expected) else 0)
                               for i, x in enumerate(order))
                    if not plug:
                        assert bits == net['initial']
                    print('   ', gate, n, out, 'projected visits', len(traces[0]))
    obj = json.dumps(net, separators=(',', ':'), sort_keys=True).encode()
    path = Path(__file__).with_name('writer-binary.json.gz')
    if write:
        buf = io.BytesIO()
        with gzip.GzipFile(fileobj=buf, mode='wb', mtime=0) as f:
            f.write(obj)
        path.write_bytes(buf.getvalue())
    assert gzip.decompress(path.read_bytes()) == obj
    print('binary plug SHA256 (uncompressed)', hashlib.sha256(obj).hexdigest())


if __name__ == '__main__':
    main(sys.argv[1:] == ['--write'])

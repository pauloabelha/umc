"""Compile and run a nearest-neighbour, single-token UMC circuit.

All rows and internal endpoints are resolved before execution. Ports 2i
and 2i+1 share switch i. Its three wires are S on old 0, S on old 1, L.
"""
from collections import defaultdict

FLAG = ((9, 13, 7), (17, 5, 15), (3336, 5, 6), (11, 1, 4), (3333, 9, 10),
        (3, 1, 8), (3335, 13, 14), (19, 3, 12), (3334, 17, 18), (3332, 3, 16))
CLEAR = [0, 0] + [1] * 8
GATES = ('gate0', 'gate1')
REQ = ('push0', 'push1', 'pop', 'reset')
REP = ('pushed', 'empty', 'bit0', 'bit1', 'restored')
# Each defined action is (write, movesLeft, next).
WRITER = (((1, 0, 1), (1, 0, 1)), ((1, 1, 1), None))


def tile(port, old):
    live, seed = old % 4, old // 4
    if live == 3 or seed == 3:
        return old, 'FAULT'
    new = live
    if port in REQ[:2]:
        new, out = 1 + int(port[-1]), ('pushed', 'push0', 'push1')[live]
    elif port == 'pop':
        out = 'pop' if live else 'empty'
    elif port == 'reset':
        new, out = seed, 'reset' if live or seed else 'restored'
    elif port in REP[1:4]:
        new, out = REP.index(port) - 1, REP[live + 1]
    else:
        out = port
    return new + 4*seed, out


def control(machine, start):
    def hub(port, old):
        q, read, phase = old // 4, (old >> 1) & 1, old & 1
        if q >= len(machine):
            return old, 'FAULT'
        if port in GATES:
            if port != GATES[phase]:
                return old, 'Lreset'
            action = machine[q][read]
            if action is None:
                return old, GATES[1-phase]
            write, left, dest = action
            return 4*dest + 1-phase, 'LR'[left] + 'push' + str(write)
        side, msg = port[0], port[1:]
        if msg == 'pushed':
            return old, ('R' if side == 'L' else 'L') + 'pop'
        if msg == 'restored':
            return (old, 'Rreset') if side == 'L' else (start, 'z')
        return 4*q + 2*int(msg == 'bit1') + phase, GATES[1-phase]
    return hub


def player(port, expected):
    # Route an interrupted return without external decisions.
    if GATES[expected] != port:
        return expected, 'WIN'
    return 1-expected, GATES[1-expected]


HUB = GATES + tuple(side+m for side in 'LR' for m in REP)


def field(value, width):
    return [(value >> j) & 1 for j in range(width)]


def compile_table(width, ports, table, pads=False):
    """Read all bits, repair unchanged bits. Share identical continuations."""
    calls, bank, memo = [], defaultdict(list), {}
    # Port of each node is the L inlet of the first flag bit.
    base = width + 2*int(pads)

    def issue(bit, zero, one):
        key = bit, zero, one
        if key not in memo:
            entry = 2*(base + 10*len(calls)) + 1
            memo[key] = entry
            bank[bit].append(entry-1)
            calls.append(key)
        return memo[key]

    def tree(p, x, old):
        if x < width:
            return issue(x, tree(p, x+1, old), tree(p, x+1, old | (1 << x)))
        new, dest = table(p, old)
        assert 0 <= new < 1 << width
        for j in reversed(range(width)):
            if ((new ^ old) >> j) & 1 == 0:
                dest = issue(j, dest, dest)
        return dest

    roots = {p: tree(p, 0, 0) for p in ports}
    wires = [[bank[x][0], bank[x][0]+2, 'FAULT'] for x in range(width)]
    if pads:
        for p in GATES:
            pad = 2*len(wires)
            wires.append([pad+1, pad+1, roots[p]])
            roots[p] = pad
    by_pin = {pin: (pins[i+1] if i+1 < len(pins) else None)
              for pins in bank.values() for i, pin in enumerate(pins)}
    for bit, zero, one in calls:
        pin = 2*len(wires)
        nxt = by_pin[pin]
        exits = [2*bit, nxt if nxt else 'FAULT', nxt+2 if nxt else 'FAULT', zero, one]
        for triple in FLAG:
            wires.append([pin+d if d < 20 else exits[d-3332] for d in triple])
    return dict(width=width, roots=roots, wires=wires,
                aux=[0]*(base-width) + CLEAR*len(calls))


def board(machine, depth, seeds=((), ()), start=0, plug=False):
    """Build a *finite* flat wiring list. Depth includes empty sentinels."""
    assert depth >= 1 and max(map(len, seeds)) < depth and start % 2 == 0
    assert 0 <= start < 4*len(machine)
    assert all(b in (0, 1) for seed in seeds for b in seed)
    tile_net = compile_table(4, REQ+REP, tile)
    hub = compile_table((4*len(machine)-1).bit_length(), HUB, control(machine, start), True)
    parts = []
    for pos in range(-depth, depth+1):
        if pos == 0:
            parts.append((pos, 'hub', hub, start))
            if plug:
                parts.append((0, 'player', compile_table(1, GATES, player, True), 0))
        else:
            seed = seeds[int(pos > 0)]
            v = 1+seed[abs(pos)-1] if abs(pos) <= len(seed) else 0
            parts.append((pos, 'tile', tile_net, v*5))
    initial, blocks, pins = [], [], {}
    for pos, kind, net, value in parts:
        width, offset = net['width'], len(initial)
        blocks.append([pos, kind, offset, width])
        pins[pos, kind] = {name: 2*offset+p for name, p in net['roots'].items()}
        initial.extend(field(value, width) + net['aux'])

    def link(t):
        if isinstance(t, int):
            return 2*offset + t
        if t in ('FAULT', 'WIN', 'z'):
            return t
        if kind == 'player':
            return pins[0, 'hub'][t]
        if kind == 'hub':
            if t in GATES:
                return pins[0, 'player' if plug else 'hub'][t]
            return pins[1 if t[0] == 'R' else -1, 'tile'][t[1:]]
        delta = 1 if pos > 0 else -1
        if t in REQ:
            if abs(pos) == depth:
                return 'EXHAUSTED'
            return pins[pos+delta, 'tile'][t]
        return (pins[pos-delta, 'tile'][t] if abs(pos) > 1
                else pins[0, 'hub'][('R' if pos > 0 else 'L') + t])

    wires = []
    for (pos, kind, net, _), (_, _, offset, _) in zip(parts, blocks):
        wires.extend([[link(d) for d in triple] for triple in net['wires']])
    return dict(initial=initial, wires=wires, blocks=blocks, gates={p: pins[0, 'hub'][p] for p in GATES},
                labels={str(p): [pos, k, name]
                        for (pos, k), tab in pins.items() for name, p in tab.items()})


def run(wires, bits, port, stops=(), limit=20_000_000, tap=None):
    """Only the old switch bit, lane and fixed wire determine the next port."""
    for n in range(1, limit+1):
        x = port >> 1
        j = 2 if port & 1 else bits[x]
        bits[x] ^= 1
        port = wires[x][j]
        if tap is not None:
            tap(n, x, j, port)
        if type(port) is str or port in stops:
            return port, n
    raise TimeoutError(f'visit limit reached at {port}')


def geometry(net):
    """Check a symbolic unit-grid embedding, including adjacent block links.

    Each x column is dedicated to one pin. Vertical tracks at y=0, horizontal
    tracks at y=1. Distinct sources reuse levels only three regions apart.
    Sink names are local sockets per region. See the guide for pin adapters.
    """
    region = []
    for pos, _, i, _ in net['blocks']:
        region[i:] = [pos]*(len(net['wires'])-i)
    socket = {'z': 0, 'WIN': 1, 'EXHAUSTED': 2, 'FAULT': 3}
    starts = {}
    for i, pos in enumerate(region):
        starts.setdefault(pos, i)
    width = max(i-starts[p]+1 for i, p in enumerate(region))
    stride, levels = 6*width+4, 3*width
    rows, incoming, sources = defaultdict(list), defaultdict(set), set()
    length = longest = highest = 0
    for i, triple in enumerate(net['wires']):
        p = region[i]
        a = i-starts[p]
        for j, t in enumerate(triple):
            x = stride*p + 6*a + 2+j
            if isinstance(t, str):
                y = stride*p + 6*width + socket[t]
            else:
                assert 0 <= t < 2*len(region)
                q = region[t//2]
                assert abs(p-q) <= 1
                y = stride*q + 6*(t//2-starts[q]) + (t & 1)
            h = 1 + levels*(p % 3) + 3*a + j
            assert x not in sources and h not in incoming[y]
            sources.add(x)
            incoming[y].add(h)
            rows[h].append((min(x,y), max(x,y)))
            distance = 2*h + 2 + abs(x-y)
            length += distance
            longest, highest = max(longest, distance), max(highest, h)
    assert sources.isdisjoint(incoming)
    for intervals in rows.values():
        intervals.sort()
        assert all(a[1] < b[0] for a, b in zip(intervals, intervals[1:]))
    return dict(switches=len(region), wires=3*len(region), pitch=stride, height=highest,
                max_wire=longest, total_walk=length, max_pin_fanin=max(map(len,incoming.values())))

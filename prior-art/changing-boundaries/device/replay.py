"""Independent row, trace, projection, wiring and capacity checks."""
import argparse
import gzip
import hashlib
import io
import json
from pathlib import Path

from switchboard import (CLEAR, FLAG, GATES, HUB, REP, REQ, WRITER, board,
                         compile_table, control, field, geometry, player, run, tile)

HERE = Path(__file__).resolve().parent


def verify_rows():
    roles = dict(tile=compile_table(4, REQ+REP, tile),
                 hub=compile_table(3, HUB, control(WRITER, 0), True),
                 player=compile_table(1, GATES, player, True))
    checks, flags = set(), []
    rows = (HERE/'contracts.txt').read_text().splitlines()
    rows += ['player gate0 0 1 gate1', 'player gate1 0 0 WIN',
             'player gate1 1 0 gate0', 'player gate0 1 1 WIN']
    for row in rows:
        role, p, x, y, target = row.split()
        if role == 'flag':
            flags.append(tuple(map(int, (p, x, y, target))))
            continue
        module = roles[role]
        w = module['width']
        bits = field(int(x), w) + module['aux']
        # Other public gate may never appear even in the interior of a row.
        stops = [module['roots'][g] for g in GATES] if role in ('hub', 'player') else []
        out, _ = run(module['wires'], bits, module['roots'][p], stops)
        assert bits == field(int(y), w) + module['aux'] and out == target, row
        checks.add((role, p, int(x)))
    assert flags == [(b, *triple) for b, triple in zip(CLEAR, FLAG)]
    assert len(checks) == 81 + 96 + 4
    print('Matched 81 tile rows, 96 hub rows, 10 flag triples from Lean and 4 player rows.')


def value(bits):
    return sum(b << j for j, b in enumerate(bits))


def readback(net, bits):
    arms = [[], []]
    expected = net['initial'][:]
    for pos, k, i, width in net['blocks']:
        x = value(bits[i:i+width])
        if k == 'tile':
            assert x//4 == value(expected[i+2:i+4]) and x % 4 != 3
            arms[int(pos > 0)].append((abs(pos), x % 4))
        elif k == 'hub':
            hub = x
        expected[i:i+width] = bits[i:i+width]
    assert expected == bits, 'leaked a marker or landing pad'
    stacks = []
    for arm in arms:
        live = [v for _, v in sorted(arm)]
        while live and not live[-1]:
            live.pop()
        assert 0 not in live
        stacks.append(tuple(v-1 for v in live))
    return hub, tuple(stacks)


def compare(machine, depth, seeds=((), ()), start=0, rounds=10):
    """Use a sparse, signed tape with a moving head as independent oracle."""
    net = board(machine, depth, seeds, start)
    bits, gates, wires = net['initial'][:], net['gates'], net['wires']
    tape = {0: start//2 % 2}
    for sign, xs in zip((-1, 1), seeds):
        tape.update({sign*i: b for i, b in enumerate(xs, 1)})
    pos, q = 0, start//4
    count = 0
    for t in range(rounds):
        phase = t % 2
        for p in GATES:
            copy = bits[:]
            assert run(wires, copy, gates[p])[0] == 'z'
            assert copy == net['initial']
        old = readback(net, bits)
        out, n = run(wires, bits, gates[GATES[phase]], gates.values())
        count += n
        a = machine[q][tape.get(pos, 0)]
        if a is None:
            assert out == gates[GATES[1-phase]] and old == readback(net, bits)
            return t, count
        assert out == gates[GATES[phase]]
        write, left, q = a
        tape[pos] = write
        pos += 1 - 2*left
        h, stacks = readback(net, bits)
        assert h == 4*q + 2*tape.get(pos, 0) + 1-phase
        actual = {pos}
        for sign, arm in zip((-1, 1), stacks):
            for j, b in enumerate(arm, 1):
                assert b == tape.get(pos+sign*j, 0)
                actual.add(pos+sign*j)
        assert all(k in actual for k, v in tape.items() if v)
    return None, count


def run_masks(machine, depth, halt):
    # Explore all positive open stops, sealed completions and restarts.
    # Idle letters add no states. All strict exits must restore the entire image.
    net = board(machine, depth)
    gates, init = net['gates'], bytes(net['initial'])
    outcomes = []
    for mask in range(4):
        open_pins = {gates[p] for j, p in enumerate(GATES) if not (mask >> j) & 1}
        seen, todo, safe = {init}, [init], True
        while todo:
            s = todo.pop()
            for pin in gates.values():
                bits = bytearray(s)
                dest, _ = run(net['wires'], bits, pin, open_pins)
                if dest == 'z':
                    assert bits == init
                    continue

                assert dest in open_pins
                if dest != pin:
                    safe = False
                s2 = bytes(bits)
                if s2 not in seen:
                    seen.add(s2)
                    todo.append(s2)
                # Passing a mark continues from the same physical pin.
                assert run(net['wires'], bits, dest, open_pins)[0] == 'z'
                assert bits == init

        outcomes.append(int(safe))
    needed = 2 if halt == 0 else 1 if halt == 1 else 3
    assert outcomes == [int(bool(mask & needed)) for mask in range(4)]
    print(f'Halt at {halt}, safety for masks empty/A/B/AB = {outcomes}')


def demonstrate(plug):
    net = board(WRITER, 2, plug=plug)
    encoded = json.dumps(net, separators=(',', ':'), sort_keys=True).encode()
    # Re-read the flat circuit. No transition table is passed to the runner.
    net = json.loads(encoded)
    name = 'plug' if plug else 'sealed'
    print(name, geometry(net))
    labels = net['labels']
    for g in GATES[:1] if plug else GATES:
        path = [(0, g)]

        def record(n, i, j, dest):
            if str(dest) in labels:
                _, role, inlet = labels[str(dest)]
                if role == 'player' or inlet in GATES:
                    path.append((n, role + '/' + inlet))

        bits = net['initial'][:]
        out, n = run(net['wires'], bits, net['gates'][g], tap=record)
        readback(net, bits)
        if plug:
            assert out == 'WIN'
        else:
            assert out == 'z' and bits == net['initial']
        path.append((n, out))
        print('   ', '  '.join(f'{i} {p}' for i, p in path))
    return encoded


def two_programs():
    # P0 halts on zero, P1 on one. The two seed bits are program and input.
    # A mismatch enters a repeatable two-cell shuttle. No wire changes.
    machine = (((0, 0, 1), (1, 0, 1)), ((0, 0, 2), (1, 0, 3)),
               (None, (1, 1, 4)), ((0, 1, 4), None),
               ((0, 0, 5), (1, 0, 5)), ((0, 1, 4), (1, 1, 4)))
    frozen = None
    for p in (0, 1):
        for x in (0, 1):
            seeds = ((), (p, x))
            net = board(machine, 3, seeds, plug=True)
            if frozen is None:
                frozen = net['wires']
            assert net['wires'] == frozen
            assert compare(machine, 3, seeds, rounds=6)[0] == (2 if p == x else None)
            bits = net['initial'][:]
            gates = net['gates']
            pin, seen = gates['gate0'], set()
            while pin != 'WIN' and (pin, bytes(bits)) not in seen:
                assert pin in gates.values() and len(seen) < 8
                seen.add((pin, bytes(bits)))
                pin, _ = run(frozen, bits, pin, gates.values())
            assert (pin == 'WIN') == (p == x)
            print('P%d input %d' % (p, x), 'WIN' if pin == 'WIN' else 'exact full-state cycle',
                  'on', len(frozen), 'unchanged switches')


def main():
    if not __debug__:
        raise RuntimeError('enable Python assertions')
    parser = argparse.ArgumentParser()
    parser.add_argument('--write', action='store_true', help='regenerate fixture and receipt')
    args = parser.parse_args()
    verify_rows()
    sealed = demonstrate(False)
    plug = demonstrate(True)
    asset = HERE/'writer.json.gz'
    if args.write:
        buf = io.BytesIO()
        with gzip.GzipFile(fileobj=buf, mode='wb', mtime=0) as f:
            f.write(plug)
        asset.write_bytes(buf.getvalue())
    assert gzip.decompress(asset.read_bytes()) == plug
    for n, obj in [('plug', plug), ('sealed', sealed)]:
        print(n, 'SHA256 (uncompressed)', hashlib.sha256(obj).hexdigest())
    early = ((None, None),)
    once = (WRITER[0], (None, None))
    for t, m in enumerate([early, once, WRITER]):
        assert compare(m, 2)[0] == t
        run_masks(m, 2, t)
    tests = 0
    for write in (0, 1):
        for left in (0, 1):
            for q in (0, 1):
                m = (((write, left, q), (1-write, 1-left, q)), WRITER[1])
                for seeds in [((), ()), ((0, 1), (1, 0, 1)), ((1,), (0, 0, 0))]:
                    for start in (0, 2):
                        compare(m, 10, seeds, start, rounds=6)
                        tests += 1
    print(f'Signed-tape comparisons with full reset probes passed for {tests} additional launches.')
    two_programs()
    grow = (((1, 0, 0), (1, 0, 0)),)
    for depth in (1, 2, 4, 8):
        net = board(grow, depth, plug=True)
        geometry(net)
        out, n = run(net['wires'], net['initial'][:], net['gates']['gate0'])
        assert out == 'EXHAUSTED'
        print('Always-right writer, depth', depth, out, 'after', n, 'visits')
    broken = json.loads(plug)
    pin = broken['gates']['gate0']
    broken['wires'][pin//2][2] = 'FAULT'
    assert run(broken['wires'], broken['initial'], pin) == ('FAULT', 2)
    print('Removed first pad L wire, saw FAULT at visit 2.')


if __name__ == '__main__':
    main()

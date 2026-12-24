"""Independent finite-state replay of the construction, including repeated tests.

A finite listing is padded by a repeating empty enumeration slot. This is
a finite truncation of the scanner modulo its ultimately constant tail.
"""
from collections import deque


def check(k, unsafe):
    ports = tuple(range(k))
    root = (None, ('root',))
    listed = tuple(tuple(p for p in ports if m >> p & 1)
                   for m in range(1, 1 << k)
                   if unsafe >> m & 1)
    # Repeat every optional name to stress the separation guard.
    listed = tuple(tuple(r for p in xs for r in (p, p)) for xs in listed)

    def pair_enum(p, q, n):
        if n >= len(listed):
            return None
        xs = listed[n]
        return tuple(r for r in xs if r not in (p, q)) if p in xs and q in xs else None

    def action(i, phase):
        tag, *args = phase
        if tag == 'root':
            return i, ('chosen', i)
        if tag == 'chosen':
            p, = args
            if i == p:
                return None
            return (p, ('dead',)) if unsafe >> (1 << p) & 1 else (i, ('scan', p, i, 0))
        if tag == 'scan':
            p, q, n = args
            xs = pair_enum(p, q, n)
            if xs == ():
                return (q, ('dead',)) if i == p else None
            if i == p:
                return p, ('tick', p, q, min(n+1, len(listed)))
            if xs and i == xs[0]:
                return i, ('gap', p, q, xs[1:])
        elif tag == 'tick':
            p, q, n = args
            if i == q:
                return i, ('scan', p, q, n)
        elif tag == 'gap':
            p, q, xs = args
            if i == p:
                return i, ('test', p, q, xs)
        elif tag == 'test':
            p, q, xs = args
            if not xs and i == q:
                return p, ('dead',)
            if xs and i == xs[0]:
                return i, ('gap', p, q, xs[1:])
        return None

    def row(i, s):
        last, phase = s
        v = None if i == last else action(i, phase)
        if v is None:
            return None, root
        j, new_phase = v
        return j, (j, new_phase)

    visits = 0
    for exposure in range(1 << k):
        # Only finite prefixes through first cross matter, since a completed
        # call restores root and all permitted self-returns have strict labels.
        seen, queue, bad = {root}, deque([root]), False
        while queue:
            s = queue.popleft()
            for i in ports:
                j, t = row(i, s)
                visits += 1
                assert (j is None and t == root) or row(j, t) == (None, root)
                if j is None or not exposure >> j & 1:
                    continue
                if j != i:
                    bad = True
                elif t not in seen:
                    seen.add(t)
                    queue.append(t)
        assert bad == bool(unsafe >> exposure & 1), (k, unsafe, exposure)
    return 1 << k, visits


def main():
    total = 0
    for k in range(2, 5):
        spectra, masks, visits = 0, 0, 0
        for unsafe in range(0, 1 << (1 << k), 2):
            if any(unsafe >> u & 1 and not unsafe >> v & 1
                   for u in range(1 << k) for v in range(1 << k) if (u & v) == u):
                continue
            spectra += 1
            m, v = check(k, unsafe)
            masks += m
            visits += v
        assert spectra == {2: 5, 3: 19, 4: 167}[k]
        total += masks
        print(f'{k} entrances: {spectra} spectra, {masks} mask checks, {visits} row checks')
    print(f'Total {total} exact policy checks, no disagreements.')


if __name__ == '__main__':
    main()

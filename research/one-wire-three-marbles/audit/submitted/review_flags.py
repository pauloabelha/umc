"""Expand each flag contract into primitive guarded contacts.

Run alongside check_monitor.py, check_counter.py and review_schedules.py.
A result is an extra stateless node which drains on the next contact.
One visitor may arrive at a result before the final BR has reset. The
joint result, at which both visitors are present, must have reset guards.
"""
from itertools import product

from check_monitor import Track, OUT
from review_schedules import cyclic
from check_counter import PLAIN, DUAL, initial


def address(i):
    # Separate the numeric name from the sorter's suffixes.
    return 's' + str(i // 2) + '_' + 'T' * (i % 2)


def main():
    if not __debug__:
        raise RuntimeError("Run without -O to enable assertions.")
    totals = [0, 0, 0]
    for table in PLAIN, DUAL:
        for mark, entry in product((0, 1), (0, 2, 1, 21)):
            if (mark and entry % 2) or (table == PLAIN and entry == 21):
                continue
            start = initial(mark, table)
            n = len(start)
            tr = Track()
            for i in range(n):
                targets = [address(row[i]) if type(row[i]) == int else row[i] for row in table]
                tr.switch(address(2 * i), *targets, start[i])
            results = {x for row in table for x in row if type(x) != int}
            for result in sorted(results):
                tr.sort(result, OUT, OUT)
            states, graph = tr.graph(address(entry), False)
            assert not cyclic(graph)
            expected = {1: 'E', 21: 'ZERO'}.get(entry, ('H' if mark else 'M') + str(entry // 2))
            bits_at_return = 0
            for i, bit in enumerate(initial(entry % 2, table)):
                for copy in '01':
                    mask, _ = tr.nodes[address(2 * i) + 'd' + copy]
                    bits_at_return |= mask * bit
            emitted = False
            for bits, positions in states:
                for tag in positions:
                    if tag in results:
                        assert tag == expected, (entry, bits, positions, expected)
                if all(tag in results for tag in positions):
                    assert bits == bits_at_return, (entry, bits, positions, bits_at_return)
                    emitted = True
            assert emitted
            totals[0] += 1
            totals[1] += len(states)
            totals[2] += sum(map(len, graph))
            print(n, mark, entry, expected, len(states))
    assert totals == [11, 8338, 14440]
    print("Contracts, states, edges", totals)


if __name__ == '__main__':
    main()

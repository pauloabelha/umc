"""Replay only static ideal local contacts; compare exact closed cost afterward."""
def run(width, value):
    # low-order bit has cell width-1. Store bit mask is indexed by cell.
    bits = int(f'{value:0{width}b}'[::-1], 2)
    wiring = {(i, 0): (i-1, 'S') if i else (0,'T') for i in range(width)}
    wiring.update({(i, 1): (width-1,'S') for i in range(width)})
    wiring.update({(i, 2): (i+1,'T') if i+1<width else None for i in range(width)})
    cursor = (width-1,'S')
    crossings = 0
    seen = set()
    while cursor is not None:
        state = (cursor,bits)
        assert state not in seen
        seen.add(state)
        i, inlet = cursor
        old = (bits >> i) & 1
        bits ^= (1 << i)
        cursor = wiring[i,old if inlet=='S' else 2]
        crossings += 1
    assert bits == 0
    return crossings

total = 0
visits = 0
for w in range(1, 11):
    for x in range(2**w):
        time = run(w,x)
        assert time + x.bit_count() == 2*x + 2*w
        total += 1
        visits += time
print(f'{total} all-input closed countdowns, widths 1–10, {visits} local room visits, zero cost disagreements')

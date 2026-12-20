"""Finite terminal-preservation screen for the pinned Minsky reference."""
from minsky import encode, run

H, B, C, PAD, Z = range(5)
TERMINALS = {B, C, PAD}

def compiled(output, protect):
    # H emits source output, then a fresh marker pair and padding terminal.
    # Z alone owns the machine's special halt production.
    return (output + (Z, Z, PAD), (B,B),
            (C,C) if protect else (B,B), (PAD,PAD), None)

def shadow(rules):
    word = (H, B)
    for _ in range(100):
        assert len(word) >= 2
        if word[0] == Z:
            return word[2:]
        word = word[2:] + rules[word[0]]
    raise ValueError("reference tag cap exceeded")

def canonical(word):
    if word and word[0] == PAD:
        word = word[1:]
    assert not (set(word) - {B, C})
    assert all(i == j for i,j in zip(word[0::2], word[1::2]))
    assert len(word) % 2 == 0
    return word[::2]

def decode(final, frontier, codes):
    # On these instances a halted tape has zero garbage, a residual
    # yA or yAA header, a nonempty terminal block sequence, then A.
    data = final[frontier:].lstrip("0")
    if data.startswith("yAA"):
        data = data[3:]
    else:
        assert data.startswith("yA")
        data = data[2:]
    assert data.endswith("A")
    token = {codes[s]:s for s in TERMINALS}
    assert all(set(w)=={"y"} for w in data[:-1].split("A"))
    labels = tuple(token[len(w)] for w in data[:-1].split("A"))
    # Destination tape can contain a paired pad from its final cleanup pass.
    if labels[:2] == (PAD,PAD):
        labels = labels[2:]
    assert len(labels) % 2 == 0 and not (set(labels)-{B,C})
    assert all(i == j for i,j in zip(labels[0::2], labels[1::2]))
    return labels[::2]

def screen():
    cases = ((B,B,C,C), (B,B,C,C,B), (C,C))
    for intended in cases:
        for protect in (True, False):
            rules = compiled(intended, protect)
            _, frontier, _, _, codes = encode(rules, (H,B))
            _, ticks, head, q, final = run(rules, (H,B), 300000)
            assert q == 3 and final[head] == "0"
            residue = final[frontier:].lstrip("0")
            assert len(residue.split("A")[0]) not in {codes[s] for s in TERMINALS}
            got = decode(final, frontier, codes)
            if protect:
                assert got == canonical(shadow(rules))
            desired = intended[::2]
            if protect:
                assert got == desired
            else:
                assert got != desired
            print(dict(input=intended, protected=protect, ticks=ticks,
                       decoded=got, expected=desired, tags=shadow(rules),
                       halt_residue=final[frontier:].lstrip("0")))
if __name__ == "__main__":
    screen()

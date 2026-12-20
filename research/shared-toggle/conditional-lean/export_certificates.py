"""Emit concrete routing checkpoints; Lean verifies each small segment."""
import contextlib
import io
from itertools import product
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "conditional-writeback"))
with contextlib.redirect_stdout(io.StringIO()):
    from probe import compile

REQUEST = ("c0a0", "c0a1", "c1a0", "c1a1")
EXITS = ("caller0:old0", "caller0:old1", "caller1:old0", "caller1:old1", "NO_TAG")

def literal(state):
    return "⟨" + ", ".join(map(str, state)) + "⟩"

def certificates(word, i):
    g, entries, common, _ = compile(word)
    ids = {s: j for j,s in enumerate(g.bits)}
    def pos(loc):
        if isinstance(loc, str):
            return len(ids) * 2 + EXITS.index(loc)
        return ids[loc[0]] * 2 + ("line", "switch").index(loc[1])
    exit_, _, history = g.execute(entries[i], g.bits)
    middle = next(j for j,row in enumerate(history) if tuple(row[:2]) == common)
    assert middle in (68, 74)
    initial = sum(int(v) << ids[s] for s,v in g.bits.items())
    decl_word = "(⟨" + ", ".join("true" if b else "false" for b in word) + "⟩ : Word)"
    command = "." + REQUEST[i]
    if i == 0:
        print(f"theorem initialization{int(word[0])}{int(word[1])} : "
              f"initBits {decl_word} = {initial} := rfl")
    start = f"(entry {decl_word} {command})"
    checkpoint = f"⟨Table.common, atMerge {decl_word} {command}, {1 << (i % 2)}⟩"
    start_cont = f"⟨Table.common, atMerge {decl_word} {command}, 0⟩"
    end = (f"⟨completion {decl_word} {command}, initBits ({decl_word}.set {command}), "
           f"{0 if word[i%2] else 1 << (i%2)}⟩")
    bases = [initial]
    for site, _, _, _ in history: bases.append(bases[-1] ^ (1 << ids[site]))
    for phase, st, en, start_term, end_term in (
        ("m", 0, middle, start, checkpoint),
        ("c", middle, len(history), start_cont, end),
    ):
        ident = phase + "".join(str(int(b)) for b in word) + str(i)
        chunk = 8
        bounds = list(range(st, en, chunk)) + [en]
        names = []
        touched = 0
        prev = start_term
        for k, (a, b) in enumerate(zip(bounds, bounds[1:])):
            for s, *_ in history[a:b]:
                j = ids[s]
                touched |= 1 if j < 28 else 2 if j < 56 else 0
            loc = pos(tuple(history[b][:2])) if b < len(history) else pos(exit_)
            term = end_term if b == en else literal((loc, bases[b], touched))
            if a == st and phase == "m":
                prev = start_term
            name = f"{ident}_{k}"
            print(f"private theorem {name} : run none {b-a} {prev} = some {term} := rfl")
            names.append(name)
            prev = term
        print(f"theorem {ident} : run none {en-st} {start_term} = some {end_term} := by")
        # The left-associated segmentation keeps every prefix a numeral.
        print("  exact " + ("chain " if len(names)>1 else "") + "".join(
                  "("+"chain " for _ in names[2:]) + names[0] +
              "".join(" "+n+(")" if k<len(names)-1 else "")
                      for k,n in enumerate(names[1:],1)))

print("/- Generated certificate. Each segment is checked by Lean's kernel. -/")
print("import Routing\n\nnamespace UMC.ConditionalMemory.Certificates\n")
print("set_option maxRecDepth 12000")
for word in product((False, True), repeat=2):
    for req in range(4):
        certificates(word, req)
print("\nend UMC.ConditionalMemory.Certificates")

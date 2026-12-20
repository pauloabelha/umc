# Nondestructive read alongside an independent toggle

Use the explicit six-gadget `three-blind` topology. Change the two
P0.switch outputs from public exits to fixed wires:
old 0 goes to P0.line (former blind A entry), and old 1 goes to
X0.line (former blind B entry). Rename the existing public A/B
outputs to read-0/read-1 respectively. Retain the existing C
entry and its only exit as the independent blind toggle.

| Public entry | Old bit | First public exit | Primitive transits | New bit |
| --- | --- | --- | ---: | --- |
| Read | 0 | read-0 | 12 | 0 |
| Read | 1 | read-1 | 8 | 1 |
| Toggle | 0 | toggle | 10 | 1 |
| Toggle | 1 | toggle | 10 | 0 |

The first two read transits choose a path by the old bit and toggle
it. The fixed continuation through A or B toggles it once more,
and the surviving return path distinguishes which read exit to
take. Thus the read is nondestructive at the ready boundary only;
a mid-traversal observer can see the mutation and interruption
must not be treated as completion. All four auxiliary bits restore
solid and the two payload bits agree at each public exit.

The Lean tick is flattened over six individual primitives; it has
no macro evaluation, externally supplied branch, or reset. Build
via `lake build` under Lean 4.24.0. The exact contract is axiom-free;
the first-exit proof uses standard axioms only. Not a set-up/set-down
pair, physical gate, or universality proof.

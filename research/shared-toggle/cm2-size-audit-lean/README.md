# Exact cost of this fixed POLYGAME compiler

The mathematical construction fixes 24 fractions. The literal device
produced by the current, deliberately straightforward compiler is not small.

| Layer | Count |
|---|---:|
| POLYGAME fractions | 24 |
| FractionLayout symbolic labels | 23,740 |
| Linear CM2 instructions | 71,220 |
| Active one-bit leaves before binary payload limbs | 2,279,052 |
| Active one-bit leaves with 15- and 23-bit banks | 2,279,128 |
| Named connectors at those widths | 284,888 |
| Wire rows at those widths | 7,122,272 |

## Count the control without compiling the large table

A multiply/restore transfer of constant k contains k+2 labels: one eat,
k bump, one done. A division/rollback by k contains 2k+1: k scan, one carry,
k done. For each fraction p/q, the two transfers and two divisions, plus
hit/miss/fault, therefore give **3(p+q)+9 labels**. There are 25 global ready
labels, including the final one; halt and fault are outside the table.
This gives 25 + 3(4,565 + 3,268) + 9×24 = 23,740. The literal duplicate
37/31 is retained. The compiler allocates exactly three target slots for
each label, including slots it does not visit; the bridge just maps
instructions. `compiledLength` and the fixed counts are kernel-checked, without
allocating a global graph or performing its repeated indexed address searches.

The [literal flat compiler](../cm2-flat-lean/README.md) uses 32 caller-tag
leaves and four connector rows per instruction, two leaves for each data
limb, six operation-tag leaves per bank and four output connector rows per
bank. Each leaf has three output wires. These are topology counts for this
compiler, not counts of molded stock parts; routing tracks, lifts, packaging
and clearances are not counted. Even a generous hypothetical 1,000-active-leaf
budget is exceeded by more than 2,279 times before memory. Grouping leaves
in one shell changes the piece count, not the number of retained gates and
connections to realize.

## Register headroom in the small 154 → 2 example

The catalogue case c=77, n=0 takes 15 successful selections, but the exact
first-enabled search tests **187** fractions including rejects. To test p/q at
x, the trial builds z=xp in bank B, moves y=floor(z/q) into bank A, and for a
nonzero remainder restores z before rolling back to x. A lowered increment
temporarily adds **two** before subtracting one. A lowered wire temporarily
adds one to A. The peak of one attempt is therefore **max(x,y)+1 in A and
z+1 in B**; rejected rules count and scratch register B starts at zero.

- A reaches **24,545** on the rejected attempt 341/46 at x=3,311 (quotient
  24,544, remainder 27); at least 15 bits.
- B reaches **5,133,899** on the rejected attempt 629/551 at x=8,162 (product
  5,133,898, remainder 231 modulo 551); at least 23 bits.

The Python audit derives these exact widths for this trace from local phase
recurrences and independently checks those recurrences against 1,572 small,
literal target instruction trials (including each fraction in the actual
priority table). It also derives 883,275,728 executed target instructions for
154 → 2; this is a count, not a full replay. The ideal dispatcher needs at
least 106 internal-plus-boundary transitions for each returning target
instruction (minimum two limb crossings, 28 arm, 72 return scan, four
connectors), giving a lower bound of 93,627,227,168 ideal transitions for the
successful run. No milliseconds are implied. The separately checked
interpreted empty program starting at 10,350 is included in the receipt as
a comparison. The peak calculation is an independent engineering audit;
Lean proves the static size and binary width implications, not the supplied
peak receipt.

This is evidence against the **naive fixed compilation** as a toy layout,
not against computational universality or against another, smaller
construction. Optimizing the bits alone would barely dent the control cost.

Reproduce with pinned Lean 4.24.0 and Python 3:

```sh
python3 audit.py | cmp audit.json -
lake build
```

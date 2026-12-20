# Small exact cost decrease inside the ideal bus family

The canonical encoding uses 1,666 literal sites (4,998 output wires).
Keeping the two existing nondestructive buses and changing only the
symbol encoding and ordering of some double writes yields 1,610 sites
(4,830 wires), a 3.36% reduction. It is still nowhere near toy scale.

For given encoding and order, write-line sharing is exactly by remaining
write suffix and final exit. In a double-write row the two orders have
the same final effect. If rows with the same exit use both orders,
reassigning them to one previously used order cannot create a line: the
remaining order already paid for all its lines. This permits exhaustive
search over one binary choice per distinct double-write exit, not merely
one choice for the entire machine. The cost is
14·(20 + high_write_lines) + 28·(41 + low_write_lines), by the existing
group construction (2 literal primitives per requested blind line).
The 24 bijections are listed in the receipt. Search ties follow the
declared Python permutation/product order, not estimated mechanics.

An outside expected fixture in the parent cell's original `check()`
must pass first. The challenger uses those independent calls unchanged,
including all 28 single calls and 104 mixed calls. Its wiring is equal
over all four initializations, each retained primitive bit is compared
against the expected target initialization, and all seven entry cuts
fail. Aggregate transits shrink 146,882→135,600 but worst single tested
call grows 1,434→1,458. No existing array proof applies to the challenger;
no physical claims, minimum over alternative bus styles, or full-system
timing promise are implied.

From `research/shared-toggle`:
```sh
PYTHONDONTWRITEBYTECODE=1 python3 bus-cost-next/search.py minsky-cell \
  | cmp - bus-cost-next/receipts.json
```

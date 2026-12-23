# Neil Bickford (2014): double-switch marble runs

**Primary source:** Neil Bickford, *Images from “Marble Runs and Turing
Machines”*, March 25, 2014, [author's G4G11 account and diagrams][bickford].
The talk was at the eleventh Gathering for Gardner. The linked original
slide-deck file was not available as a verified copy for this reconstruction.
This is therefore a source-grounded, independently written reconstruction of
two mechanisms described in the author's own text, not a recovered original
netlist, and not a complete mechanization of his complexity proof.

**Subsequent assessment:** Lenny Pitt, *Turing Tumble is Turing-Complete*,
Theoretical Computer Science (2023), [author's preprint][pitt], distinguishes
Bickford's polynomial-space simulation from a model supporting arbitrary
unbounded computation. The distinction matters.

## 1. Native basis: one marble, double switches, wires

A Bickford double switch has two branching entrances, each with a left and
right destination. A single retained Boolean controls both branches. Entering
either entrance takes the branch selected by the old bit and complements the
shared bit. Left/right polarity here is merely a naming convention. A wire
carries the marble from one output to the next input. The model permits cycles.
No gravity-only or actual manufactured-device result is implied.

| Entrance | Old state | Selected branch | New state |
|---|---:|---|---:|
| Front | 0 | Front-0 | 1 |
| Front | 1 | Front-1 | 0 |
| Back  | 0 | Back-0 | 1 |
| Back  | 1 | Back-1 | 0 |

Lean: `cross`, `cross_twice`. Both mouths genuinely share the same state.
By contrast the UMC S/L primitive has one branching entrance and one fixed-exit
toggling entrance; one can obtain a fixed-exit toggle from a double switch by
merging that entrance's two output wires. The converse is not established by
this observation.

## 2. Cyclic n-switch

### Source argument

Bickford uses a cyclic station network. Each station has a mark of whether
the marble has visited it and a bit belonging to the emulated larger switch.
A writing circuit marks stations and flips their stored bits until the
marble encounters its original mark. An erasure circuit then cleans marks
without further flipping stored bits. The return location is recognized by
its local state, rather than by a caller number carried in the marble. An
auxiliary phase distinguishes the two encounters at the original station.

### Explicit reconstruction

Each station in `Bickford.lean` contains four double switches:

- **R**: visit marker; entrances W (writing) and E (erasing).
- **B**: retained blue bit; entrances W (writing) and D (reading).
- **P**: local phase marker; toggled on arrival from R.W's old-one branch.
- **Q**: read helper; two entrances selected by the two outputs of B.D.

For a ring of *n* stations, use cyclic-next wires for the W and E routes.
The following netlist is a local reconstruction of the described mechanism,
not a claim that the author's depicted modules use exactly these four
double-switch instances or this wiring.

| Site | Entrance | Old 0 leads to | Old 1 leads to |
|---|---|---|---|
| R | W | B.W | P |
| R | E | R.W | next R.E |
| B | W | next R.W | next R.W |
| B | D | Q.0 | Q.1 |
| P | first | next R.E | B.D |
| Q | 0 | B.D | exit 1 |
| Q | 1 | B.D | exit 0 |

Every row flips precisely the named switch and determines the wire using
its old value. No route can inspect a station ID, a neighboring station's
state, an index, a global clock, or a source-language operation.

Initially every R, P and Q is zero, all B's agree on one bit, and the marble
enters R.W of the chosen station. The first lap visits every R.W and B.W
once; each R now equals one and each B has flipped. On return, R.W clears
the original station's mark and P flips to one, routing the marble into
the erase lap. Each other R.E now clears its mark. The original station's
R.E is the first old-zero encounter, so it routes through R.W to clean
the marker and then through P to reset the phase. B.D and Q are crossed
twice each, restoring B and Q while decoding the new B value at the exit.

Lean represents the marble's station as the head of a cyclic list.
Rotation models a fixed wire to the next station; all other station state
is carried untouched. Station tags appear only in the observer's state,
never in branch decisions.

### Mechanized statements

| Declaration | Guarantee |
|---|---|
| `write_station`, `write_pass` | Two primitive visits per station; R marked and B toggled across an arbitrary list. |
| `beginErase`, `erase_station`, `erase_pass` | Enter erasure at the origin; one visit clears each remaining R without changing B. |
| `finishErase` | Return marker and phase reset; B and Q restored by local read. |
| `nSwitch` | For every positive ring size, the original caller station is the exit station, every B flips, every auxiliary bit resets, and the exit reports the new B. |
| `nSwitch_beforeExit`, `exit_absorbing` | Immediately preceding primitive visit is not an exit; absorption rules out any earlier exit. |

With *n* = 1 + the length of the caller's successor list, this reconstruction
uses **4n double-switch sites**, including the local read helpers, and
**3n+8 primitive crossings** per traversal: 2n to write, 2 to enter erase,
n−1 to erase the remaining stations, and 7 to clean and read at the caller.
These counts exclude transport and passive wires. They are our concrete
reconstruction costs, not measured counts from Bickford's original machine.

## 3. Caller-recovery scan

### Why it exists

The original description's function-call circuit must return the caller
identity as well as a result. If two caller tracks merge without recording
which caller arrived, the subsequent computation cannot reconstruct that
identity. Bickford's described remedy is to store the caller, compute a
result, and search a marker array to recover the caller's return route.

### Explicit reconstruction of the search subcircuit

Use two double switches per physical station, a marker M and a helper H.
All are initially clear. An incoming caller reaches its own M.mark
entrance, flips its marker, then merges with other callers' departure
tracks. After the shared function, the marble arrives at the array's first
M.scan entrance. The marker is read destructively; its helper routes the
marble either through a second read to restore a false marker and advance,
or through a reset path to recover a true marker and exit locally.

| Site | Entrance | Old 0 leads to | Old 1 leads to |
|---|---|---|---|
| M | mark | shared function | shared function |
| M | scan | H.0 | H.1 |
| H | 0 | M.scan | local caller exit |
| H | 1 | H.0 | next M.scan |

Each row flips its named retained bit. At an unmarked station four primitive
visits restore M and H and move to the next station. At the uniquely marked
station three visits clear both switches and exit there. No branch reads an
integer caller's identity. The suffix is not visited.

Lean: `markCaller`, `skipBlank`, `findCaller`, `skipPrefix`,
`callerSearch`. For a caller preceded by *k* stations the search takes
exactly 4k+3 crossings. The proof assumes a single outstanding call and a
unique selected marker. It does **not** implement the separate storage of
the function result, the joint output rail n*x+f(x), or recursive nested
calls.

## 4. The full complexity claim: not yet mechanized here

Bickford's source describes a polynomial-space tape-machine construction
using the larger switches, a caller-preserving gadget, tape-cell storage,
and program connections. The account reports PSPACE-completeness of the
finite double-switch halting problem and an illustrative three-state Busy
Beaver circuit containing 259 single switches, 852 double switches and
3,756 paths. Those reported counts are not a reproduction or a directly
comparable UMC resource benchmark.

To complete an independent mechanization of the original complexity result,
recover or reconstruct and explicitly distinguish the full function-return
pair, the tape-cell network, the end-of-tape convention and program wiring.
Then prove finite source-step simulation, polynomial-size compilation,
halting equivalence and PSPACE membership. The present file does not assume
those missing contracts as axioms. Neither source's finite construction nor
this formalization establishes a fixed unbounded stored-program interpreter,
a qualified physical mechanism, or an independent novelty theorem for UMC.

## 5. Reproduce

From the directory containing `Bickford.lean`:

```sh
lean Bickford.lean
```

Checked with Lean 4.24.0. Audited statements depend only on standard Lean
axioms `propext` and `Quot.sound`, or no axioms; no `sorry`, `admit` or
new axioms. No physical experiments were performed. This module imports only
Lean's standard library.

[bickford]: https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/
[pitt]: https://arxiv.org/abs/2110.09343

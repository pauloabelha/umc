# The Fixed Wiring Edition · 29 December 2026

[Open the PDF](https://umc-rust.vercel.app/book/Universal-Marble-Computer-Fixed-Wiring.pdf) · [Virtual booklet](https://umc-rust.vercel.app/) · [Editorial record](EDITORIAL.md) · [Previous PDF](https://github.com/pauloabelha/umc/blob/4abacd66342141f2e424cad7db5fbe5e43b92794/research/vtech/papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf)

The illustrated cover links to Chapter 1, the contents and the simulator. The first chapter derives the output `01010101…` from the successive turns of one marble and shows why its rocker retains only the parity of the lap count. By Chapter 11 the reader can tell which of two programs ran by inspecting the tape. Both programs start on the same track with the same data and halt in the same state over the same bit. Pages 45–51 show how to find the difference.

## Rebuild the PDF and lesson map

Use Node 24 and Python 3.12 with ReportLab 4.4.10 and PyMuPDF 1.26.6. Set `INTER_DIR` to the directory with Inter_400Regular.ttf and Inter_700Bold.ttf. Set `DEJAVU_DIR` to the directory with DejaVuSerif (regular, bold and italic) and DejaVuSansMono (regular and bold). See [layout.py](layout.py) for defaults. From the repository root run

```sh
edition=research/vtech/papers/umc-course/editions/2026-12-29
npm ci
python3 -B "$edition/build.py"
npm run build
python3 -B "$edition/verify.py" --dist
(cd "$edition/../.." && sha256sum -c FIXED-WIRING-SHA256SUMS)
```

[build.py](build.py) writes the course PDF and [chapters.json](../../../../lab/booklet/chapters.json) together. [verify.py](verify.py) checks bookmarks, page numbers, index destinations, exercise and answer links, glyphs, layout, lesson targets and the deployed file tree in `dist`. Supply `--previous path/to/earlier.pdf` to check that earlier external links survive. Third-party URLs receive a syntax check only.

The build uses stable metadata, the [opening plate](art/README.md) and the [previous edition’s plates](../2026-12-28/views/). Font or renderer changes can affect the digest. Inspect the rendered pages before updating the checksums after an intentional revision.

## Check the two writers

[writers.py](writers.py) draws the two tape histories and the sixty common cells. [WritersCheck.lean](WritersCheck.lean) checks both program lengths, the exact common data, the encoded outputs and the decoded tuples against the [verified examples](../../../../../shared-toggle/universality/Examples.lean). Run with the repository’s Lean toolchain from the repository root.

```sh
check="$PWD/research/vtech/papers/umc-course/editions/2026-12-29/WritersCheck.lean"
(
  cd research/shared-toggle/universality
  lake build Examples Writers UniversalRead Full &&
  lake env lean -DwarningAsError=true "$check"
)
```

The example concerns the ideal interpreter. The two inscription lengths alone do not bound the space a run needs.

## Check the circuits

- [opening.mjs](opening.mjs) and [programs.mjs](programs.mjs) execute the examples used by the book. [traces.py](traces.py) lays out the program traces and [records.py](records.py) builds the wiring tables.
- [The schedule test](../../../../lab/booklet/relay/test.mjs) checks the costs on pages 21–23. It records how many contacts the helper still owes at the control exit, then follows the circuit back to readiness. Run `node research/vtech/lab/booklet/relay/test.mjs` from the repository root.
- [relay.py](relay.py) draws the [two-barrel circuit](../../../../lab/booklet/relay/wiring.mjs). [circuits.py](circuits.py) checks the DECJZ wiring and uses the [wheel experiment](../../../../lab/booklet/discharge/README.md) for the simulated paths on page 26.

## Recursive component language (30 December)

Each component record follows one structure: purpose, 3D candidate or explicit
placement gap, named wiring, children and ports, retained state, transition
table and readiness/qualification. `component_records.mjs` observes the same
recursive component interpreter used by the virtual booklet; the Python
renderer does not implement transitions. The phase controller is an open
cut of the existing one-barrel Shared Bit and its trace is replayed for both
initial data poses and both contact priorities. Its 3D parts are unplaced,
not a stock installation. The two-barrel alternative, shared counter and
complete processor still lack independently qualified connected stock
geometry. Program and direct universal-family records describe the existing
instruction and cell interfaces, not a physical layout. No mechanical or
universality theorem is changed.

Build additionally needs Graphviz (`dot`) and Pillow. Rebuild the PDF and
lesson destinations together with the command above. All displayed finite
protocol rows (other than the two explicit boundary summaries of the phase
controller) are observed from the existing interpreter; program records give
a named executed input, and the universal-family record gives the general
transaction contract rather than a finite exhaustive table.

### Wiring grammar

The diagrams contract serial one-inlet/one-outlet identity transport using
the existing `routesOf` traversal. Every projected edge retains the ordered
source leaf IDs and signed height differences. A known rise is red (even
when net height falls); a nonincreasing route with a descent is green; a
known level route is blue. Unresolved geometry is grey/dashed. A T-08
declared descent can be shown as such without inventing its missing
numerical height. Colors describe a model route, not physical
qualification. Supports have no traversal ports and are excluded only from
the diagram, never the assembly. Green contours are leaves; brown contours
are composites. The simple closed loop pins its lift as an observation
checkpoint. The projection does not prove timing or multi-marble transport
equivalence or alter any state transition.

The chapter opens informally, then teaches the transport contract,
Merge, levers and the subsequent compositions. The core transition tables
have executable derivation examples: local leaf contacts for Merge, Barrel
and Sorter, actual switch visits for arithmetic/registered boards, and
full Blind contact orders for both Shared Bit designs. The instruction
and universal-family views remain explicitly abstract interfaces; physical
placement and complete stock qualification are still open.

### Admission, concurrency and transition tables

The component tables now have exactly four groups: Inlets, State before,
State after, Outlets. Each named inlet has one column containing the marble symbol directly. The single Outlets column names the actual destination and marble type. Same-type marbles are fungible; repeated symbols count multiplicity. A dash means no emission. The barrel state uses one Held column (B, C or no retained marble), and a mixed discharge lists the outlet and two distinct marbles without implying order. Each accepted transition row has exactly one arriving marble at one physical inlet. Retained marbles belong to state, and scheduling history belongs to execution traces. Closed loops label their return observation rather than inventing
a public outlet. The table rows are generated from the actual admitted
transition cases, including the material and port of each emission.

`audit-merge-order-dec30.mjs` executes both explicit arrival schedules of
Merge connected to a Bit and checks the different material-labelled exits,
identical final pose and rejection of a missing schedule. Its transition table uses only the eight executed single-arrival cases (compressed by material independence); the two overlapping requests are separately labelled diagnostic traces. The diagram
depicts the source logical connections without a fabricated physical
placement. The example is outside serialized external admission.
Concurrency.py distinguishes a completed public request from physical
readiness and gives the sorter-delay order/tolerance inequalities as
conditional mathematical contracts, not measured timing bounds. The
two-meeting barrel construction remains the untimed causal protocol.

### Economical tables and typed state

The public transition grid uses one column per inlet, and a single column
listing only the actual outlet and marble type. For multiple marbles it names
each port and all emitted types explicitly. A dash means no emission; B, C denotes two separate
emissions, not a new type or an ordered sequence. The encoding is checked
by decoding it back to the exact emitted multiset from execution. The opening, barrel, Merge→Bit and sorter-delay examples follow
the same four group bands. The state convention is recursive: logical
atomic Bool and Marble, optional/collection/ordered collection and named
products as appropriate. Boundary state types are projections of explicit
local and pending transport state; this is an exposition of the existing
interpreter, not a new runtime type checker. The web inspector's separate
renderer is unchanged by this PDF-only revision.

### Parametric marble symbol

M means an arbitrary admitted marble, either B or C, whose identity is
preserved throughout the row. For the ten declared material-independent
single-marble components, `marble_cases` compresses the executed cases and
checks exact multiset equality after re-expanding every M to both B and C.
The 80 admitted catalogue rows become 58; no row is removed from a
material-dependent or restricted-role protocol. This expresses the
conditional logical contract, not equivalence of unqualified physical
behavior. The Merge→Bit counterexample now distinguishes identities M1/M2
and replays both orders for all four material assignments (eight runs),
rather than conflating identity and material. Type symbols B/C remain in
the barrel, sorter, helper and restricted control protocols.

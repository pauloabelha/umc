# Resource comparison in common native bases

## What is being compared

The Bickford-basis construction here is an independent completion of
the cyclic double-switch and caller-preserving ideas reported in 2014,
not the original historical machine. The UMC comparator is the existing
**Direct** binary tape compiler in the universality Lean development,
not the separate fixed seven-state stored-program interpreter.
Pitt's native construction is the proof-derived query/computation
marble protocol.

We use one shared source example: the three-state unary-eraser,
initial head=1 and tape 010 on cells 0,1,2. It makes four ordinary
moves and then halts without changing the bit on that final read.
It visits cells 1,2,1,0,1 and ends with head=1 and tape 000.
Bickford's generic halt output currently reports head and tape;
UMC's direct halt also reports the final source state, and Pitt's
stopped route likewise encodes its state. The common comparison
is the same successful source execution and shared head/tape
outcome, not equality of every output convention or every
out-of-capacity behavior.

## Units: do not conflate them

A double switch and an S/L site are distinct native primitives:

- **Double (Bickford):** two separately identifiable branching mouths;
  both visit and complement the same retained bit.
- **S/L (Ani/UMC):** one branch-and-complement entrance and one
  fixed-exit complement entrance.

The mutually supporting ideal translations are formalized in
`Basis.double_to_sl` and `Basis.sl_to_double`.

To implement one S/L in a double-switch vocabulary, merge the two
output rails on its second mouth and keep the first mouth branching.
This uses one double-switch site and one double-switch crossing,
excluding the merge hardware and transport.

To implement a double switch in an S/L vocabulary, use two S/L sites:
each public entrance enters its own line and is wired to the other's
switch mouth. At a ready boundary both bits agree; after two visits
both have flipped and the correct old-bit branch and mouth are known.
`Substitution.Example.pair_contract` validates the local first exit.
`ResourceComparison.pair_context_iff` instantiates the general
substitution theorem in arbitrary fixed wiring, so the replacement
also works inside a recurrent context and not merely as an isolated
component. Literal replacement uses exactly two sites and two
primitive crossings, with intermediate dispatch/commit bookkeeping
not counted as primitive crossings.

## Parametric site counts

For an n-state binary source:

| Construction | Native sites per cell | In S/L basis | In double basis |
|---|---:|---:|---:|
| Independently reconstructed Bickford ring cell | 12n double | 24n S/L (literal expansion) | 12n double |
| UMC Direct cell | 20n+1 S/L | 20n+1 S/L | 20n+1 double (second-mouth merge) |

Bickford's construction uses 3n mouths, each with four double switches.
`ResourceComparison.substituted_sites` derives the 24n count from the
actual native station records. UMC's existing `Direct.footprint`,
`Direct.siteAt_inj` and `Direct.siteAt_valid` establish the numbered
20n+1 native S/L site footprint, excluding dormant padding and wires.
For n>0, `ResourceComparison.footprint_comparison` proves 20n+1<24n.

**These are upper bounds for these specific compilations under literal
basis translation, not minimality or separation theorems for the two
models.** In particular, the site ordering reverses when both are
expressed in the double-switch basis. There is no demonstrated lower
bound of 24n for arbitrary S/L realizations of the Bickford-style cell,
and no proof that either model requires asymptotically more resources.
The shared linear asymptotic order is not evidence of a new universality
principle.

## Exact same-source example

| Measure | Bickford native | Bickford literal S/L expansion | UMC Direct native | Pitt native protocol |
|---|---:|---:|---:|---:|
| Sites per cell | 36 double | 72 S/L | 61 S/L | not yet an audited equivalent count |
| Sites for three visited cells | 108 double | 216 S/L | 183 S/L | not compared |
| Switch crossings | 315 double | 630 S/L | 405 S/L | unknown at primitive-contact granularity |
| Extra semantic route events | 19 | not switch crossings | native edges included in primitive execution | different phase convention |
| Total native protocol phases | not applicable | not applicable | not applicable | 24 |
| Activated marbles | 1 ideal circulating token | same | 1 ideal circulating token | 10 releases |

The native Bickford 334-event trace was already proved in
`BickfordExample.unaryOne`. Here `ResourceComparison.countRun_erases`
proves that a pure accounting observer projects exactly onto the
original step function; `native_counts` independently checks the
full actual trace as 315 switch crossings and 19 explicit wire
events. This is not merely an arithmetic estimate.

UMC's `UMCObservable.DirectCompiler.unary_trace` is an exact raw
Steps theorem for 405 native S/L visits, proving the same head/tape
and terminal state 2. The successive costs are 60,60,45,100,140
for states 0,0,1,1,2 respectively (including the last unchanged
halt read). `Direct.instruction_exact` is the general native local
cost theorem.

The 216-to-183 site comparison and 630-to-405 crossing comparison
therefore concern both systems expressed in **S/L sites/crossings**.
For this specific literal expansion, UMC uses 15.3% fewer retained
sites and 35.7% fewer primitive crossings. Conversely, in the
double-switch basis Bickford's direct counts are 108 sites and 315
crossings; UMC's literal merge translation gives an upper bound of
183 sites and 405 crossings. Claiming an architecture-independent
efficiency advantage would be false.

Pitt's `PittRefinement.unaryOne_halt` verifies 24 protocol phases and
10 consumed marbles. A protocol phase may include more than one
physical gear/bit contact, and the marble count is a different
resource. Comparing 24 to 405 or 630 as switch costs is invalid.
A complete fair comparison would flatten and count his native gear
rows, scan traffic and query/triggers under a common qualified
primitive model, and state how supply and passive routing are treated.

## Checking literal flat expansion

`ResourceComparison.Flat.translated` automatically expands every
site in the existing flattened 36-double-switch three-state cell
into the exact two-S/L-site pair. It preserves all original static
wire destinations under port renaming, including feedback and
the distinct fault outlet. The expected output states duplicate
each original retained bit and claimed visit counts are doubled.
The kernel checks all six state/bit combinations with the common
finite certificate checker. The expanded graph uses 72 S/L sites.
Breaking one pair's internal LINE wire makes the checker reject
the document (`translated_cut_rejected`).

In addition `Flat.nativeBoardUnary` rebases and connects three explicit
36-site cell graphs through their left/right program exit rails. The
kernel verifies the entire 108-double-switch board's 315-crossing
trace, final halt at head 1, and all final retained bits. The literal
expansion `Flat.translatedBoardUnary` is a 216-S/L-site static graph;
`translatedBoard_checked` and `translatedBoard_contract` kernel-check
its entire 630-primitive-crossing first-exit trace, with all paired
retained bits and the exact same halt rail. A boundary halt or capacity
exit remains distinct. This is a concrete reconstruction exercise,
not recovery of the historical network, not a proof of physical
geometry, and not a footprint theorem over arbitrary machine graphs.

The original Bickford report of a much larger three-state Busy Beaver
instance must not be used as a same-source speed or size comparison:
the circuit, program, boundary and exact source convention have not
been recovered. All qualified comparison counts above exclude passive
wires/merges, crossings, elevations, supports, transport, lifts and
mechanical energy. Those may change relative physical feasibility.

## Reproduction

```sh
lake env lean ResourceComparison.lean
```

Checked using Lean 4.24.0, with kernel-decided finite certificates
and theorem dependency audits. The native Direct proof, local pair
substitution and native accounting remain independently inspectable.

# Bickford: a native tape-cell completion

This is an **independently reconstructed completion**, not a transcription
of the full circuit shown by Neil Bickford at G4G11 in 2014. His original
[account][bickford] explains a double-switch ring, caller-recovery search,
tape storage and bounded Turing-machine simulation. The previous
[BICKFORD.md](BICKFORD.md) documents source-grounded reconstructions of
the ring and marker search. The complete original machine netlist was not
available in a verified copy.

Here we go further in the native double-switch basis. A binary transition
table is compiled into a finite tape of explicit ring transactions.
The purpose is to establish what this basis can achieve and make comparison
possible without attributing a new construction to the historical author.

## 1. Initial encoding

Let the source have n states, a binary alphabet and a finite tape of width w.
The source transition table maps (q, old bit) to (write bit, destination),
where destination is halt, left with a specified next state, or right with
a specified next state. A halt can write the current cell before exiting.

A cell is a cyclic n-switch of the earlier construction, but with **3n
mouths**: one read mouth per state, and two restoration mouths per state.

| Mouth | Number |
|---|---|
| Read(q) | q |
| Restore(q,0) | n+2q |
| Restore(q,1) | n+2q+1 |

Each mouth occupies one station with four actual retained double-switch
bits R, B, P and Q. The state of the tape cell is the common B value.
In a ready cell R, P and Q are all clear. The source head and finite-control
state are represented by the marble's physical cell and state-specific
entry port.

The fixed station order is 0 through 3n−1 and wraps to 0. A native
`Board` holds the actual station records of every cell, not a second
copy of the logical tape. `compile` builds the ready initial state
and `compile_related` proves that it encodes the source input.

## 2. Local read

A marble entering Read(q) traverses the source-grounded cyclic ring.
Every blue bit flips; all visit, phase and read-helper bits reset.
The marble exits the same station and the selected output reports the
**new** bit. Hence the old bit is the other branch.

With 3n stations the exact primitive visit count is

    τ(n) = 3(3n)+8 = 9n+8.

`oneVisit` derives the full result from the native earlier `nSwitch`
theorem. `oneVisit_notEarlier` proves no earlier exit can have occurred.

## 3. Conditional write

The old bit has now been observed through a physical exit rail.
For each read-mouth output, the program determines a fixed destination:

- If the required write equals the new bit, leave immediately for the
  specified next cell/state or halt port.
- Otherwise, the required write must equal the old bit. Connect the
  output to Restore(q,old), whose traversal flips the common blue bit
  again. Both outputs of that restoration mouth lead to the specified
  next cell/state or halt port.

The `wire` function is a compiler description of these fixed output
wires, not an executable source instruction hiding inside a component.
`execute` actually runs `Bickford.run` and reads the ending station
and output rail. The evaluator uses the proved exact τ budget. It rejects
unexpected routes; it does not fix them.

## 4. Preserve context and fixed topology

The second visit does not carry a symbolic q or old bit in the marble.
The restoration **mouth itself** is the retained transient address,
determined by the read-exit wire before the return traversal begins.
The ring exits where it entered, so the restoration output identifies
the fixed destination.

In the native simulator the head of a station list is the marble's current
position. Reentry rotates the same list to a different fixed inlet.
It does not rebuild the stations or alter their local state. The
`anchorBy_rotation` theorem proves that this operation is a cyclic rotation,
not arbitrary permutation. The stronger `anchorBy_offset` theorem proves
the lookup implementation equals a rotation by the ordinal in the
immutable station-ID sequence. `staticOffset_stateIndependent` shows that
identical physical layouts have identical offsets for every mutable switch
state. `native_tags` proves a primitive crossing never changes a tag and
only stays in place or takes the cyclic-successor connection.

Accordingly station IDs are observer labels for prewired components.
The lookup can be precompiled from the installed ring order and fixed
target mouth. It is not counted as a marble operation and does not
consult any mutable state. Reentry is a declared ideal wire and not yet
a physically qualified route. The full common flat-netlist correspondence
and geometric realization remain distinct obligations.

## 5. Completed machine step

The theorem `cell_correct_any` proves that every correctly initialized
binary cell reaches the commanded destination, writes the required bit,
restores all auxiliary state and preserves the underlying set of sites.
The proof allows the cyclic list to have any previously selected origin.

`boardStep` reads the marble's current cell and state-specific inlet and
calls this actual primitive evaluator on that cell. It changes only the
visited station records, and the exit wire routes to the physical
neighbor or an external port. No source tape transition is called by
`boardStep`. `board_correct` proves that the completed physical-cell
transaction implements `tapeStep`, including the halt and capacity
outcomes.

## 6. Finite prefix induction

`board_prefix` lifts the local correctness theorem by induction over
the requested number of completed machine transactions. Both directions
are explicit in `board_prefix_forward` and `board_prefix_reflect`.
The bounded target is neither an unrolled trace specific to an input
nor a collection of test cases. One program-dependent board can run
multiple input tapes encoded in its station bits.

This is a mathematically sufficient bounded-machine simulator. A full
complexity-class proof would additionally formalize the source-machine
encoding, polynomial compiler size/time under a stated input model,
and the finite-system halting algorithm's polynomial space bound.
Those are not asserted as Lean theorems here. In ordinary mathematics,
a fixed-width polynomial-space source is naturally reducible to this
bounded simulator, but this is not a recovered proof of Bickford's
original full construction. A uniform infinite extension and a
fixed stored-program interpreter are separate stronger goals.

## 7. Halt, capacity and complete readout

The source and target both expose three distinct control categories:
running, halted, or capacity exhausted with the attempted direction.
A move beyond either edge is a capacity failure, not a source halt.
The transition's write has already occurred in this convention.

`haltAt_iff` and `capacityAt_iff` prove the two terminal observations
separately at each completed checkpoint. `finite_readout` reflects
a successful target prefix to a source prefix with identical control
and every tape bit decoded by `readCell`. No observation repairs a
wrong state.

## 8. Control return and resource supply

The intended native architecture is a single circulating marble on
fixed ideal wires. Its return transport must be supplied independently
of the logical switch proof. The model assumes repeated transport is
available; it does not assert perpetual motion, gravity-only recurrence,
or a measured energy budget. Mechanical geometry, elevator feasibility,
contact simulation, and toy-scale qualification are open.

The proven counts for this independent reconstruction are:

| Unit | Cost |
|---|---:|
| Native double-switch sites per binary cell | 12n |
| Native double-switch sites on width-w tape | 12nw |
| Primitive switch visits when the bit changes | 9n+8 |
| Primitive switch visits when it does not change | 18n+16 |

The site count excludes passive wires, transport, supports, and return
energy. The visit count excludes travel time along wires. `site_count`
checks the cell's exact retained site count, while `cell_correct_any`
checks the visit cost in both cases.

## 9. Comparison without changing native mechanics

Bickford's ring has two branch-and-flip mouths per double switch.
UMC's S/L primitive has a branch-and-flip mouth and a fixed-exit toggling
mouth. They should not be counted as identical pieces. For a conditional
comparison, if one uses the standard two-S/L shared-bit pair for each
double switch, a direct replacement of every site in this reconstruction
would use at most 24n S/L sites per binary cell. This is a replacement
upper bound, not a minimal compiler and not a physical-part count. In
the reverse direction a double switch can act as one S/L site by merging
the two outputs of its second mouth. Hence UMC's direct 20n+1 S/L-site
binary cell can be expressed in at most 20n+1 such double-switch sites
under that ideal wiring translation. The comparisons concern these
specific constructions and the same n-state binary source contract
only; they establish no strict optimality bound and do not include
passive wires or transport. The 12n bound is ours, **not a claim about
Bickford's published circuit**.

Pitt's native construction instead separates finite control from a
tape of geared rows and uses query/computation marble phases with
fresh supply. Its current five-phase and two-credit protocol counts
are counts of protocol events and authorized marbles, not individual
double-switch crossings. Comparing 5 to 9n+8 as though they were the
same operation would be invalid. Structural comparison is legitimate:
both use explicit initial encoding, source read, conditional write,
preservation of context, completed transition, prefix induction and
distinguished terminal observations, while keeping native mechanisms
and resource assumptions separate.

## Verification

```sh
lake env lean BickfordRefinement.lean
```

Lean 4.24.0 checked all declarations. Audited conclusions depend only
on standard Lean axioms (propext, Quot.sound and, for the ordinal
rotation lemma's list reasoning, Classical.choice), or no axioms.
No custom axioms, admitted goals or physical demonstrations.

[bickford]: https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/

# Audit the FUN universality theorem

The direct compiler is now an independently buildable proof, with no tag
system, fixed seven-state graph, oracle table or 28 generated row
certificates. The fixed interpreter remains a separate theorem. Neither
theorem establishes that unmodified VTech parts obey the mechanical model.

## The strongest small statement

Read [OneBarrelDirect.lean](OneBarrelDirect.lean), `pair_terminal_exact`.
For **every** finite binary Turing machine table `M`, every initial
configuration `c`, and every admitted schedule `d`, the following are
equivalent, for any terminal label `z` and complete switch store `s`:

1. An actual sequence of abstract one-barrel calls from the compiled
   initial assembly reaches terminal `z` with store `s`.
2. The ordinary Turing machine performs a finite run to a halting
   configuration `f`, `z` is precisely its head address and state, and
   `s` is the canonical encoding of its complete final tape.

There is no assumed `Works` device, no correct-output premise and no
decoder filtering out bad endings. In particular, the invalid terminal
`none` is impossible from a canonical start. The result includes every
auxiliary marker, not only the data bits. The adjacent `pair_progress`
states nontermination iff every finite number of primitive calls exists.
This rules out both a spurious halt and a deadlock in the discrete model.

## Inspect the definitions, not the tactics

| Object | Exact source | What to check |
|---|---|---|
| Machine | [BinaryMachine.lean](BinaryMachine.lean) | A finite table `Fin n → Bool → Option (Action n)`; `none` halts. |
| Ordinary execution | [OrdinaryTape.lean](OrdinaryTape.lean) | Infinite signed tape; each step updates one bit, head moves ±1, run is inductive. |
| Primitive semantics | [Neighbor.lean](../fixed-neighbor/Neighbor.lean), `step`, `outlet`, `changed` | One bit flips, its selected outlet determines a fixed wire; terminal has no successor. |
| Path | [PrimitiveTrace.lean](../signed-prefix/PrimitiveTrace.lean), `Steps` | Finite sequence of actual primitive transitions, not an observational relation. |
| Wiring | [Flag.lean](Flag.lean), [Dispatch.lean](Dispatch.lean), [Design.lean](Design.lean) | Literal 10-site flag; static address/caller/outlet lookup. `M` chooses wires at elaboration, never examines the live tape. |
| Storage/readout | [Dispatch.lean](Dispatch.lean), `memory`; [Direct.lean](Direct.lean), `inspect` | One data bit per address, all markers initially clear; readout uses the resulting store. |
| Barrel physics abstraction | [OneBarrel.lean](OneBarrel.lean), `moveC`, `moveH`, `tick`, `collect` | Pair discharge is enabled only with both marbles present; helper/control moves consume actual local transitions. |
| Native network | [OneBarrelSimulation.lean](OneBarrelSimulation.lean), `pass`, `run` | Follow the actual returned channel, update retained bit, preserve or advance each helper's return stage. |
| End-to-end theorem | [OneBarrelDirect.lean](OneBarrelDirect.lean), `pair_terminal_exact`, `pair_progress` | Raw terminal equivalence and progress for the concrete pair implementation. |

The primitive encoding uses **next exit**, not the last physical pose;
the physical rocker flips and follows its new pose. The conversion is
explicit in [Relay.lean](Relay.lean), `flip` and `lever`. The tree
representation uses historical numeric addressing (1024 subdivisions,
external labels from 3332). It is not a claim that padding is a physical
part: [Footprint.lean](Footprint.lean), `footprint`, proves every
reachable inlet lies among exactly the enumerated (20n+1) available
sites per square. That theorem also holds for arbitrary starting flags.
No unreachable padded read is treated as evidence of a physical route.

## Why the assumptions are not vacuous

- `n` is a finite state count. `Fin 0` has no configuration; the claim
  includes all nonempty finite machine tables. The concrete two-state
  witness in [UniversalityWitness.lean](../../../prior-art/UniversalityWitness.lean)
  really writes a one, advances its head and halts; a second program never
  halts and has every finite native prefix. The schedule type is inhabited
  by `concreteSchedule`.
- The local theorem [OneBarrel.lean](OneBarrel.lean), `meetings`, checks
  all 12 starting cases: 2 requests × 2 data bits × 3 helper-return
  stages. Its induction covers **all** admitted priority words, not
  just one path. The first exit, exact write itinerary and contact
  potential (including up to two owed return contacts) are all checked.
  The scheduler is work-conserving: an enabled event must happen.
  A jam, lost marble or indefinitely withheld physical delivery is
  outside this abstract component model, not a proved impossibility.
- `pair_works` is a theorem about the explicit `follow` transition
  implementation, not an assumed working component. At network
  boundaries the helper stage is retained, rather than reset.
- The direct graph is program-specific and unbounded in address space.
  Its claim is Turing universality in the usual extensible-memory sense,
  not a universal fixed finite toy. The fixed-interpreter route has a
  different quantifier: one graph, all finitely supported input
  inscriptions. See [Full.lean](Full.lean), `Seven.universal`, and
  [OneBarrelFixed.lean](OneBarrelFixed.lean), `Interprets` and
  `universal`. `Bounded` limits initial nonblank support, not time or
  work space. The fixed output is an entire tape relative to the final
  head, not its absolute coordinate; the direct output preserves both.

## Proof structure and size

| Import closure of | Before (9b935ae) | After this split |
|---|---:|---:|
| Direct ideal universality | 47 files / 2,499 lines | 9 files / 868 lines |
| Direct one-barrel universality | 72 files / 6,106 lines (combined import) | 14 files / 1,695 lines |
| Fixed interpreter alone (ideal) | 64 files / 4,615 lines | 67 files / 4,636 lines |
| Fixed interpreter + discrete barrel | shared combined import | 72 files / 5,465 lines |

Counts are project-source import closures, including comments, proof
terms, generated data and unused declarations in imported modules; not
minimal theorem dependency closures. The direct route now contains 59
syntactically counted named definitions/types at the ideal layer and
112 at the barrel layer, versus 453 and 595 in the prior import closures.
This reduces imports rather than shrinking proofs by weakening a claim.
`Core.lean` lives in the older Minsky directory but contains only a
generic tree, local switch transition and loop evaluator; no machine
table. The direct dependency audit also checks the compiled theorem
itself, not just the import list.

Build in an empty directory with only the selected sources:

```sh
cd research/shared-toggle/universality
python3 verify_minimal.py
```

The isolated build includes `Footprint` and the positive/nonhalting
witnesses (16 modules total). See the [integrated evidence](../../../research/verified-stack/evidence/universality-minimal-2026-12-26/README.md).
For the larger fixed interpreter and all historical refinements use
`python3 verify.py --jobs 2`. The historical source snapshot is preserved
in Git; the refactored sibling modules have explicit reviewed hashes.

## A falsifiable local check

In [BarrelMutation.lean](../../../research/verified-stack/evidence/universality-minimal-2026-12-26/BarrelMutation.lean),
change just the helper's first phase destination: send it back to the
barrel instead of the data lever. The mutated device still reaches the
correct through outlet and a structurally valid receipt after eight
contacts, but returns the **unchanged** bit. This axiom-free kernel check
shows why outlet agreement alone is insufficient. The adjacent
`sharp_bound` checks a real priority word attaining 14 contacts, with
the correct two-tip/one-write itinerary and no debt left.

[FixedWitness.lean](../../../research/verified-stack/evidence/universality-minimal-2026-12-26/FixedWitness.lean)
also instantiates the separate fixed-interpreter route with an ordinary
two-state writing program, a bounded blank tape, and **every** admitted
barrel schedule. It obtains an actual raw halt and the correct decoded
configuration, rather than merely assuming a correct encoder.

The independent statement-closure report now counts **56 project definitions
and 6 inductive types** for the ideal raw-terminal theorem, and **102
definitions and 12 inductive types** for the raw one-barrel theorem,
including generated administrative declarations. The
[exact list](../../../research/verified-stack/evidence/universality-minimal-2026-12-26/statement-dependencies.log)
lets a reviewer inspect each dependency rather than trusting a count.

# Marble-computation prior art

This directory separates independent reconstructions of earlier authors' ideal
mechanisms from the UMC construction. Formalizations are new Lean work, not
Lean code written by the original authors. The scope of each theorem is given
in its accompanying source note. Neither a proved transition table nor a
discrete simulation is, by itself, mechanical qualification.

## Entrance protection

| Manuscript | Question |
|---|---|
| [When May a Marble Stop?](fun-label-cut-edition/FUN.pdf) | Which entrances must be protected in an explicit table, even when every completed call resets it? |
| [Where does the machine end?](student-label-cut-edition/STUDENT.pdf) | How can one trace the examples and derive the proofs by hand? |
| [Computational Power under Changes of Boundary](boundary-spectrum/SPECTRUM.pdf) | Which effective families of safety languages can restart permissions realize? |
| [What Can a Reset Machine Compute?](changing-boundaries/BOUNDARIES.pdf) | How can local returns expose an arbitrary tape machine, and what do reset time and predecessor counts bound? |
| [How Much Can Two Visits Compute?](short-call-edition/SHORT-CALLS.pdf) | What changes when the input lists only local switches and their wiring? |

[Extensible machines and switch replay](changing-boundaries/README.md) · [Proof map](label-cut/README.md) · [Literature review](label-cut/PRIOR-ART.md) · [Replay guide](protection-experiments/README.md) · [Lean build receipt](verification.log)

## Sources

- Neil Bickford, *Marble Runs and Turing Machines*, G4G11 (2014).
  [Author's report and diagrams](https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/).
- Lenny Pitt, *Turing Tumble is Turing-Complete*, Theoretical Computer Science
  (2023). [Author preprint](https://arxiv.org/abs/2110.09343),
  [journal article](https://doi.org/10.1016/j.tcs.2023.113734).
- Ani et al.: *Trains, Games, and Complexity*.
  [Author preprint, version 2](https://arxiv.org/html/2005.03192v2).
  In particular Fig. 3(e), Figs. 12 and 15, Theorem 2.9 and Corollary 2.10.
  The toggle switch/toggle line is not a novel UMC primitive.

## Reproduction

With Lean 4.24.0 and Lake installed, run `lake build` in this directory.
The declarations at the ends of the source modules report their axioms.
The project deliberately uses only Lean's standard library.

## Comparison principles

- One circulating token is not new: Bickford already uses one circulating
  marble and a retained caller marker.
- Destructive read followed by restoration and an extensible tape are not
  new: Pitt treats both. His construction involves additional ball releases.
- A universal deterministic finite-state gadget basis is not new: Ani et
  al. prove a general construction from their toggle switch/toggle line.
- UMC's direct construction has a proved upper bound of 20n+1 switch sites
  per binary tape cell for n source states, excluding passive transport.
  The fixed interpreter uses 1,666 switches per four-symbol cell; its
  program is encoded in initial switch states, not its wiring.
- A numerical comparison must compile the same source program, count each
  primitive under an explicit translation, and include memory, routing and
  initialization. Bickford's entire Busy Beaver example cannot simply be
  divided by UMC's per-cell bound. No relative optimality is established.

See the [UMC Lean development](../research/shared-toggle/universality/README.md)
for exact halt, output, and finite-prefix theorems. See the root
[Constitution](../CONSTITUTION.md) for evidence standards.

## The common language

| Layer | Checked artifact |
| --- | --- |
| The individual authors' constructions | [Bickford](BICKFORD.md), [Pitt](PITT.md), [Ani et al.](ANI.md) |
| `Common.lean` | Partial deterministic step, trace concatenation, unique first exit, finite simulation with bounded overhead |
| `Network.lean` | Typed component, state ownership, static wiring, disjoint composition, frame invariance, merge obstruction |
| `Basis.lean` | Mutual ideal refinement of the double switch and switch/line; actual two-site network; cut-wire negative control |
| `Normalize.lean` | First-exit contracts for the Bickford ring, Pitt read, Ani edge duplicator, and the existing UMC four-site graph (imported unchanged) |

The proof vocabulary is a candidate generating set, not a theorem of minimality.
Each source representation retains its own native proof. The normalized
contracts do not yet transplant each full compiler into the generic network
representation. In particular: Bickford's unavailable complete netlist,
Pitt's integrated polling construction, and Ani's fully flattened generic
compiler into Fig. 3(e) remain separate obligations.

### The shared problem: which information survives a merge?

A marble's present path can carry information, but a deterministic merge
erases distinctions between paths unless the histories have different
retained states. The formal obstruction is
`Network.merged_histories` / `Network.merge_requires_memory`.
The elementary lower bound `Network.three_callers_one_bit` rules out
recovering three caller identities from only one Boolean after a merge.

These are standard deterministic-state observations, not a claim of new
computability theory. They yield a useful comparison:
Bickford's cyclic marks preserve caller identity; Pitt's geared state and
query balls transfer information between stages; Ani's construction uses
replicated reader banks and dedicated setter paths; UMC's direct compiler
preserves shared data with its caller-specific return marker. Distinct
costs follow, and the same first-exit contract can express readiness after
a destructive read, a restoration or a state update.

A paper can compare the **allocation of bits to paths and retained state**,
under fixed wiring, rather than assert novelty merely because the machines
have different mechanical parts. The next decisive result is an exact
same-table comparison after flattening both prior and UMC constructions to
the same primitive vocabulary. Neither the common language nor a smaller
individual gadget alone constitutes a novel universality theorem.

## Certificate-backed extraction (second pass)

The approach is proof by reflection, in the spirit of Lean's
[LRAT certificate checker](https://lean-lang.org/doc/api/Std/Tactic/BVDecide/LRAT/Checker.html).
Unlike a native-evaluation axiom, the examples use `decide +kernel`.

- `Certificate.lean`: finite state/port tables and fixed wiring, local
  state mutation, finite certificate checker, soundness and bounded
  completeness. The specification validates port bounds, unique transition
  keys, legal initial and final state ranges, positive length and exact first exit.
- `certificates/*.json`: actual input files; four local examples derived from
  UMC, Bickford, Pitt and Ani, plus a cut-wire counterexample. JSON is used
  instead of YAML to avoid another parser. `CertificateImport.lean`
  elaborates data into an ordinary term, not a new axiom.
- `ExternalCertificates.lean`: imports those files, checks them in the
  kernel, verifies equality to the intended descriptions and produces a
  reusable first-exit theorem. Use a fresh build when changing the data.
- `Cycle.lean`: separates control recurrence from provision of activated
  carriers. Under its explicit abstract resource model, a precharged
  reservoir and an external supply produce the same finite logical prefix;
  a depleted reservoir yields a different outcome. Credits are not joules;
  the return mechanism and its energy budget require separate proof.
- `Schema.lean`: a candidate abstract theorem, not yet a universal
  construction. If a refinement supplies positive first-exit simulations
  for ordinary source transitions and source halt, and proves that the
  concrete readout observes a genuine terminal, the generic theorem
  `halt_iff` establishes exact source/target halting and decoded output,
  with a bounded overhead for finite prefixes. Before using it to claim
  universality, instantiate every premise from the actual wiring and
  prove uniform extension of memory.

Reproduce the import and verification from this directory:

```sh
lake clean
lake build
lake env lean ExternalCertificates.lean
```

A newly authored description can be imported using
`def example : Document := certificate_file% "certificates/example.json"`,
then checked with `theorem verified : checkDocument example = true := by decide +kernel`.
A successful finite check does not establish completeness of an unbounded
machine proof. The native tracks retain the unresolved full source proofs
above. Keep refactoring them independently; extract new common objects or
laws only after their real instances work and a negative control can fail.

## Three checked instances and interoperability

The source-first study now has three independent native realizations of
the same two common proof interfaces:

| Machine | Terminal observation interface | Extensible family |
| --- | --- | --- |
| Reconstructed Bickford network | [BickfordObservable](BickfordObservable.lean) | [BickfordMemoryFamily](BickfordMemoryFamily.lean) |
| Pitt Turing Tumble | [PittObservable](PittObservable.lean) | [PittMemoryFamily](PittMemoryFamily.lean) |
| Existing UMC fixed universal line | [UMCObservable](UMCObservable.lean) | its `RadiusFamily` |

The [human proof comparison](HUMAN-PROOF-COMPARISON.md) and
[UMC bridge](UMC-OBSERVABLE.md) explain the exact scope. The Bickford
construction is new reconstruction from the author's available 2014
description. Pitt's verified instance is a native ideal phase model,
not integrated stock hardware qualification. UMC's fixed universal line
uses its actual existing primitive graph and corrected readout. The
separate binary Direct route is also bridged to the raw step function;
the exact direct unary example has 405 native switch visits, whereas
Bickford and Pitt count other kinds of events. No relative physical
efficiency follows from one such count.

[A related-work audit](RELATED-ALGEBRA.md) identifies established
feedback/first-exit, gadget simulation, and computability precedents.
[Interop](Interop.lean) builds actual simulation objects of the pinned
MIT-licensed [UniversalityDB](vendor/UniversalityDB/SOURCE.md) interface:
[InteropExamples](InteropExamples.lean) for Bickford and Pitt, and
`UniversalLine.exportSimulation` / `FiniteLine.exportSimulation`
for UMC. These do not replace the richer native readout and capacity
results. Mathlib's StateTransition.Respects is a closely related mature
formalization; a separate required dependency has not been added.

## Reproducible integrity gate

Run from this directory with Lean 4.24.0:

```sh
python3 verify_integrity.py
```

The verifier checks all locked source bytes, cleans and rebuilds the
integrated native and prior-art libraries, rejects nonstandard axioms and
warnings, audits every public PriorArt theorem and checks critical native
dependency paths. The historical main receipt is preserved at commit 2f4d19b (202 locked files,
169 build jobs, 3,739 audited declarations, 127 dependency checks).
The [combined receipt](verification.log) verifies 452 locked files, 345
Lake jobs, 8,019 audited PriorArt/MarbleCore theorem declarations and
202 dependency checks. One memory-heavy independent job was isolated
and retried with identical source; see the [integration evidence](../research/verified-stack/evidence/integration-2026-12-26/README.md). Counts include supporting and generated theorems;
they do not count independent research discoveries.

Change a locked definition only through explicit review of its claim and
dependent contracts; do not regenerate the lock to conceal a failure.
The source-level audit cannot replace a proof that a mechanical part
realizes a transition, nor does it establish novelty or universal minimality.

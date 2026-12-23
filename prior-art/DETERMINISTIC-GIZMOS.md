# Deterministic I/O: a restricted response to the gizmo question

**Later verified results (23 December, subsequent to the original review):**
`LanguageTensor.public_language_iff`, `DirectedQuotient.class_execution_iff`
and `ChungCompatibility.quotient_projection` now establish the precise
directed composition, admissible routing classes, and strict projection
of the original unrestricted tensor/quotient respectively. The latter
recovers successful public I/O histories under the unique-inlet condition,
not the unrestricted whole language. See CHUNG-COMPATIBILITY.md and
PAPER-CLOSURE.md for exact scope. FiniteResidual and Progress additionally
prove finite-state realizability and finite-cover progress classification;
ExecutableHiding proves actual bounded evaluation equals classical hiding
under a verified cover. The historical proposals below remain useful for
understanding the original gaps, not as a current checklist.

## Why the question is relevant

Chung, Demaine, Diomidova, Hendrickson, Hu, Layers, Lynch and Nag,
[*Gadgets and Gizmos: A Formal Model of Simulation in the Gadget Framework
for Motion Planning*](https://arxiv.org/html/2612.10147v1)
(arXiv preprint, December 7, 2026), §6.2 asks how their framework
could treat fully deterministic input/output gadgets. Their existing
formalism treats sets of legal traversal sequences, composes gadgets
through tensor and quotient, and restricts to exposed locations.
The original definitions require unrestricted self-loop insertion and
transitive closure. We do not claim that these requirements are wrong:
they model the agent's ability to remain at a location.

In a deterministic I/O execution, the control token arrives at a
particular input port, the gadget's state fixes its exit (if any),
and fixed wiring chooses a unique next inlet. A marble does not get
to select another permitted traversal or wait in order to change its
state. Paths which never reach an output need to be distinguished
from normal halts. This is why we specialize rather than import the
unrestricted quotient unchanged.

## The verified restricted algebra

| Layer and source | Lean result |
|---|---|
| Stateful I/O component and trajectory | `Network.Component`, `IOLanguage.trace` |
| Deterministic I/O language (typed disjoint input/output) | `IOLanguage.Language`, `next_functional`, `behavior` |
| Residual language after a history | `residual_native` |
| Every such prefix-closed functional language has a history-state realization | `realize_language` |
| Why a raw strict I/O language is not an unrestricted gizmo | `not_unrestricted_selfloop` |
| Tensor, independently owned state, disjoint tagged ports | `DirectedTensor.tensor`, `tensor_trace`, `tensor_language` |
| Directional fixed wiring, including merging and feedback | `IOLanguage.context_run` |
| Hiding actual internal ports after a successful outward crossing | `DirectedWiring.hidden_iff`, `completion_unique` |
| Recursive context equivalence after hiding | `DirectedWiring.hidden_equivalent` |
| Native local first-exit and no-exit evidence lifts to arbitrary branchless context | `Substitution.context_iff` |
| Different native assemblies with equivalent local traversal languages preserve reachable complete boundary locations | `DirectedGizmos.positions_iff` |

All listed modules were individually checked in Lean 4.24. The
history-state realization and hidden component are mathematical
behavioral abstractions: for an arbitrary language or an unbounded
run their classical choices need not be computable. They are never
used as a physical execution oracle. The concrete executor and
finite certificate checker use the original finite transition data.
An undefined local traversal requires explicit no-successful-exit
evidence for certified substitution. It may represent internal
deadlock or divergence; equal success languages do not make those
physical executions identical.

## What remains before claiming a contribution answering §6.2

1. Formalize the directed counterpart of the authors' language-level
   tensor/quotient/hiding operations on arbitrary tagged histories,
   compose those histories into contiguous deterministic wire paths,
   and check equivalence to the independently defined operational
   executor. Binary tensor and operational hiding already checked.
2. Specify exactly how our partial I/O model relates to the total
   primitive transitions of Ani et al. and to their public-port
   distinction. A deterministic internal cycle can make a composite
   partial even with total leaves. Entry aliases must not be silently
   identified with distinct physical ports. This needs explicit
   faithful domains or a counterexample.
3. State what is preserved: success and complete boundary outcomes,
   absence of spurious output; stronger distinctions among blocked,
   divergent, resource-depleted and terminal states require their own
   outcome contract. Physical timing or energy is not a consequence
   of traversal-language equivalence.
4. Prove the relationship to published gadget simulations by a
   precise translation, give a separation example, and check known
   results or countermodels. Do not claim the whole open direction
   resolved merely because our operational model is deterministic.
5. Seek independent, demanding review of the exact theorem statements.

The point is not to claim that state machines, trace languages,
relational simulation, or feedback are new. The candidate contribution
is a specific deterministic algebra with compositional verified native
realizations, explicit failure and memory/resource obligations, and
a three-machine case study that tests the theory rather than merely
illustrating it.

See [RELATED-ALGEBRA.md](RELATED-ALGEBRA.md) and
[SUBSTITUTION.md](SUBSTITUTION.md) for primary-source comparison and
the verified cut/feedback/divergence examples.

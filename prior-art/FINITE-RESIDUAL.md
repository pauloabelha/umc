# Finite residuals characterize finite deterministic I/O behavior

This is the directed deterministic version of a residual-language
(Myhill–Nerode-like) argument. It is a behavioral automata result,
not a claim of novelty for language quotients and not a theorem about
mechanical realizability.

## Objects

Use the existing `IOLanguage.Language` with distinct typed input and
output ports. A legal history is a finite list of completed I/O events
(i,o). The language contains the empty history, is prefix-closed, and
is functional in the next output after every legal history and input.

For a legal history h its residual is the predicate
R_h(t) = legal(h ++ t), including arbitrary finite continuations t.

`FiniteResidual.ResidualState` consists of reachable extensional
predicates R_h with their legal-history witness hidden in a proof.
Two residual objects are equal if the predicates are equal; choosing
different representative histories does not create different states.
`residualSetoid` and `quotientMap_injective` /
`quotientMap_surjective` identify this representation with the precise
quotient of legal histories by pointwise residual equivalence.

Illegal histories are not states. We do not add an implicit sink
accepting or rejecting illegal histories, a no-op traversal, or an
output-selection oracle.

## Main theorem

`AtMost l n` is the proposition that the reachable residual set
injects into Fin n. This avoids depending on Mathlib's Fintype
cardinality API. It is equivalent to a finite cover by indexed
residuals (`finite_cover_iff`), and to a finite cover by indexed
legal-history representatives (`history_cover_iff`), where duplicated
representatives do not increase the number of distinct residuals.

**Finite residual characterization** (`finite_residual_iff`):

> There are at most n reachable residuals if and only if the language
> is realized by a deterministic partial I/O component on Fin n.

Necessity: a complete native history reaches a unique retained state.
The existing `residual_native` theorem identifies its derivative
language with the language from that state. `native_bound` chooses
one native state for each residual, shows different residuals cannot
share their chosen state, and therefore injects the residuals into
the native finite state alphabet. Unreachable native states do not
add reachable residuals.

Sufficiency: from a residual R and input i, either there is no legal
one-event continuation, or the functional language axiom gives a
unique output o. The successor residual is
R'(t) = R((i,o)::t). It is reachable via the corresponding extension
of any legal history witnessing R. `quotientMachine` implements this
behavior on residual states, and `quotient_accepts` proves exact
continuation-language agreement at every residual, not just the initial
one. Given an injection of residuals into Fin n, `finiteMachine`
implements the same transitions on those indices. Indices outside the
image may be padded with an arbitrary recovery state but are unreachable
from encoded legal histories; `finite_trace` proves that all completed
finite traces from an encoded state finish in the image. Thus the bound
is simultaneously necessary and sufficient. If a smallest n exists,
it is also the minimum state cardinality among deterministic partial
I/O realizations of this behavior.

## Computability limits

`quotientMachine`, the history-index recovery, and the abstract
finite-state realization use classical selection and proposition
decisions. They demonstrate existence; they do not compute equivalence
of arbitrary predicates or produce a finite transition table from an
unrestricted language specification.

For a supplied executable table there is a separate interface.
`CertifiedTable` pairs concrete transition values and state-to-residual
certificates. Its `correct` field verifies both legal successors and
the absence of legal outputs at blocked entries. `tableMachine`
performs only the supplied transition function, no predicate search.
`table_realizes` proves that such a checked table realizes the intended
language. For finite input ports, an explicit enumerated row table can
instantiate this interface; the theorem does not synthesize one from
an arbitrary mathematical predicate.

## Concrete minimality check

A component with one entrance, old-bit output and bit complement has
two distinct reachable residuals. `toggle_two` proves the upper bound,
and `toggle_not_one` rules out a one-state realization. The distinction
is a one-event continuation after the first toggle: its possible old-bit
output differs from the initial history. This illustrates residual
cardinality, not a lower bound on physical component count.

## Reproduction

```sh
lake env lean FiniteResidual.lean
```

Lean 4.24.0 checks every declaration. The dependency audit uses only
standard Lean axioms (propext, Quot.sound, and Classical.choice where
explicit selection is needed), with no custom axioms or admitted goals.

# Vector figures for the mathematical paper

These are deliberately abstract diagrams. They do not depict a mechanically
qualified component or a toy-scale manufacturing design. All arrows refer
to static ideal wiring or native protocol transitions, with different event
counts and energy assumptions explicitly distinguished.

## Figure 1 — Native vocabulary and literal basis translations

[01-native-bases.svg](01-native-bases.svg)

(a) A S/L site, as in Ani et al.'s Figure 3(e), has two entrances sharing
one retained Boolean. Both flip the state, but only S reports the old bit
through its outlet. (b) Bickford's double switch exposes the old bit through
either branching mouth. Merging the two B outlets realizes the S/L line
without removing its state update. (c) Two S/L sites cross-wired from each
site's line outlet to the other site's switch inlet realize the double
switch when their bits agree at each boundary. The A-entry example displays
the intermediate unequal pair. The output labels follow the actual
`Basis.pairCircuit`; branch outputs from site B are public A outputs and
vice versa. The exact correspondence, two-crossing visit bound and broken
wire counterexample are proved by `Basis.double_to_sl`,
`Basis.sl_to_double`, `Basis.pair_network_step` and `Basis.cut_pair`.
Neither direction makes a claim of physical equivalence or minimality.

## Figure 2 — Directed composition with tagged visits

[02-directed-contraction.svg](02-directed-contraction.svg)

An illustrative two-S/L-site network using the exact `Basis.slVisit`
rules. From initial store (A,B)=(0,0), the legal local A history consists
of the switch visits with outputs S₀ then S₁; B's line visit flips its bit.
Class X identifies A.S and A.S₀, class Y identifies A.S₁ and B.L, and
class Z exposes B.L′. The unused A line ports and unused B switch ports are
not drawn; they can each belong to singleton classes. These classes satisfy
the at-most-one-inlet rule. The shuffle [A₁,A₂,B₁] is legal site-wise and
forms a directed X→X→Y→Z route. Adjacent contraction yields the public
history [(X,Z)], but the retained endpoints are (0,1), not (0,0).
The genuine A₁ feedback visit and an inserted inert original-port stutter
both project to (X,X); only the latter may be erased. This example
illustrates `LanguageTensor`, `DirectedQuotient` and the checked
`ChungCompatibility.contraction_blocks`,
`ChungCompatibility.contracted_iff`,
`ChungCompatibility.projected_execution_iff` theorems.
It is a schematic instantiation of their definitions, not a separately
formalized or collision-simulated hardware example.

## Figure 3 — One abstract checkpoint step, different native carriers

[03-checkpoint-carriers.svg](03-checkpoint-carriers.svg)

The upper diagram depicts `Common.FirstExit` and
`Observable.Refinement`: a source step is witnessed by a positive
finite native path, related ready endpoints, and no premature ready
checkpoint. The lower diagrams summarize the different native control
return mechanisms, not the exact geometry or complete primitive paths:
Bickford's ideal single token follows static wires, Pitt's protocol
requests a query release and then a selected computation release,
and UMC's direct compiler uses caller markers and shared data switches.
The corresponding checked instances are `BickfordObservable.refinement`,
`PittObservable.refinement`, `UMCObservable.UniversalLine.refinement`,
and `DirectObservable.refinement`. The Direct-specific schematic
also illustrates the distinct control carrier shared by both UMC
constructions; it is not an exact seven-state line circuit. Transport or
gravity supply assumptions are not mathematical refinements of one another.
A phase, a primitive switch visit, a marble release and a physical
energy expenditure are different quantities.

## Fixed-interface separation and its boundary repair

[04-terminating-separation.svg](04-terminating-separation.svg) is the
older illustration of the terminating counterexample.
[05-insulation.svg](05-insulation.svg) is Figure 1 of the revised
FUN manuscript and the shared student illustration. Panels (a) and
(b) specify the equal completed functions and the distinguishing
ordinary history from the initialized bit zero. Panel (c) exposes
fresh entries through a stateless directed identity per entry,
while the original feedback stays attached to the old private inlet.
The original bit and wires are preserved. Each completed traversal
gains one ideal native visit. In both wrapped networks the former
distinguishing history is rejected, and all finite public histories
agree. See `BoundaryWrapper.wrapper_language` and
`BoundaryWrapper.Regression.separation_removed`. This is an ideal
schematic, not a manufactured mechanism.

## Reproduction and inspection

The shared SVGs were parsed and rendered through Inkscape at their
respective declared dimensions. The rendered figures were visually inspected.
For print-vector embedding, use for example:

```sh
inkscape 01-native-bases.svg --export-filename=01-native-bases.pdf
```

SVG text remains editable and selectable. Figure numbering is provisional
until manuscript placement.

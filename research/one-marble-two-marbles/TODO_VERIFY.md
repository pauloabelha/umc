# Citation audit for One Marble, Two Marbles, or a Copier?

## Open human checks

- **UNVERIFIED — Cairns (2018) journal wording and numbering.** Cite the preprint v2 for section references. Do not attribute a conjecture about the line or half-line to Cairns.
- **UNVERIFIED — attribution of the exact ordered two-switch detour.** Ani et al. give an edge duplicator and an implementation of a toggle pair. Their text establishes precedents. Use the explicit traces in Appendix C to justify the present route and reset. Inspect the wiring in Figures 12 and 15 before claiming circuit identity.
- **UNVERIFIED — priority.** The comparisons below establish specific precedents. They cannot certify that any result is the first of its kind. No finite ARRIVAL complexity frontier is assumed.
- **UNVERIFIED — edition equivalence.** The pointers below refer to the linked texts. No independent check of every publisher reprint, supplementary file or bibliographic field is implied.

## Primary passages checked

| Source | Passage and limit of the comparison |
|---|---|
| [Ani et al.](https://erikdemaine.org/papers/GadgetsIO_TCS/paper.pdf) | Figure 3(e) names the toggle switch/toggle line. Figures 12 and 15 supply related gadgets. Section 5.4, Figures 41–42, uses two mobile items and duplicated splitter states with a grouper to control spacing. Arbitrary fair delays require a separate proof. |
| [Auger, Coucheney and Duhaze](https://drops.dagstuhl.de/storage/00lipics/lipics-vol241-mfcs2022/LIPIcs.MFCS.2022.12/LIPIcs.MFCS.2022.12.pdf) | Theorem 31 treats the destination on a stopping tree-like rotor multigraph. |
| [Ban, Hu and Lin](https://arxiv.org/pdf/1207.7154) and [Peres et al.](https://arxiv.org/pdf/1206.4742) | Section 2, Table 2.1 of the former and Section 2, equations (4)–(5) of the latter supply the multiplicative lattice and decomposition. Neither pointer establishes the circuit reduction. |
| [Bond and Levine I](https://arxiv.org/pdf/1309.3445) and [II](https://arxiv.org/pdf/1409.0169) | I, Lemmas 4.3–4.4, compares legal and complete executions and gives the finite halting dichotomy. The strip applies its own batch comparison. II, §7, distinguishes finite work at each processor from finite total work. |
| [Cairns v2](https://arxiv.org/pdf/1508.00161v2) | Section 2.5 distinguishes planar sandpile and periodic unary grid conjectures. Section 2.5.1, Figure 7, uses two message types for the crossover. |
| [Cocke and Minsky](https://cs.famaf.unc.edu.ar/~hoffmann/cc18/p15-cocke.pdf) | Section 2 introduces deletion number two and the text develops Turing simulation via tag systems. The specific compiler is checked separately. |
| [Dohrau et al.](https://arxiv.org/pdf/1605.03546) and [Haslebacher](https://drops.dagstuhl.de/storage/00lipics/lipics-vol334-icalp2025/LIPIcs.ICALP.2025.95/LIPIcs.ICALP.2025.95.pdf) | Definition 2 and Lemma 1 concern switching flows. Haslebacher §2.1 treats balanced separators. |
| [Hoang](https://www.research-collection.ethz.ch/server/api/core/bitstreams/5fa373e7-1715-4fa8-9643-915d2bdf9696/content) | Lemma 2.10 and Figure 2.1 give a binary replacement with a prescribed cyclic sequence. Multiple emissions and substitution require additional work. |
| [Holroyd, Levine and Winkler](https://arxiv.org/pdf/1511.00422) | Theorem 1.3 gives emulation, Corollary 1.5 characterizes recurrent functions, and Theorem 2.5 gives a linear-plus-periodic description for recurrent finite abelian processors. Theorem 2.4 uses eventual periodicity in general. |
| [Minsky](https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf) | Table 14.8-1 appears on printed p. 279. Its 28 entries correspond to the state-major fixture under the symbol and exit codes in lean/line492/source/Fixture.lean. The prose starts at q2 and the example on p. 280 shows q1. The supplied Lean compiler uses its own launch at q7, control index 6, as defined in ExactMinsky.lean and Interpret.lean. |
| [Müller and Orenshtein](https://arxiv.org/pdf/1511.05896) | Lemma 6 uses a scalar zero criterion on the unary tree for finiteness of the first k excursions. |
| [Pitt](https://arxiv.org/pdf/2110.09343) | Gear bits couple state. Section 6 describes the timed polling mechanism, including the possible race and its prevention. |
| [Webster](https://arxiv.org/pdf/2310.01004) | The state definition on PDF page 6 records a call stack with switching positions of suspended components. |

Source checks are separate from formal proofs. Lean verifies execution on a specified table independently of its historical attribution.

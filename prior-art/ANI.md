# Ani, Demaine, Hendrickson and Lynch: a universal gadget basis

**Primary source:** [Trains, Games, and Complexity: 0/1/2-Player Motion Planning through Input/Output Gadgets](https://arxiv.org/html/2005.03192v2), arXiv version 2, 2023, §§1.5, 2.3.3–2.3.4, Figs. 3, 9, 12–15, 21–22. The relevant published claim is Thm. 2.9 and Cor. 2.10, not a claim to have built a physical marble-run computer.

## Scope and correspondence

The authors use a directed branchless network of finite-state I/O gadgets. A single agent traverses an inlet, changes that gadget's state, and follows the selected outlet to the next inlet. Non-deterministic player-controlled routing is outside this reconstruction.

| Source object | Lean reconstruction |
| --- | --- |
| Fig. 3(b) read, set-up, set-down entrances | `PriorArt.Ani.visit` |
| Fig. 9 duplicator of one-output line | `Fig9.advance`, `Fig9.correct`, `Fig9.internal` |
| Fig. 13 three toggle switches / three toggle lines | `Fig13.advance`, `Fig13.correct`, `Fig13.internal`, `Fig13.lineCounts` (expanded-line interface) |
| Fig. 14 conversion to nonmutating branch and setters | `Fig14.advance`, `Fig14.correct`, `Fig14.subroute_flips` (expanded-route interface) |
| Fig. 21 switch with k possible outputs | `encode`, `readChain`, `setChain`; contracts `readChain_correct`, `setChain_correct` |
| Fig. 22 independently addressed read switches | `bank`, `readBank`, `setBank`; contracts `readBank_correct`, `setBank_correct` |
| Thm. 2.9 static outlet-to-private-setter wiring | `Table`, `compile`, `traverse`; `compiler_step`, `blocked`, `compiler_sequence` |

A k-state switch needs k−1 binary switches. Our bit orientation is down for the first q switches and up thereafter to encode q. A read takes the down outlet to the next switch; the first up outlet terminates, or the last wire terminates if all are down. Every setter sets each bit to the desired threshold orientation via its specified set-up or set-down entrance. The Fig. 22 arrangement has a separate reader chain for each external input. Its setters traverse every reader chain to reestablish a common state. Thus the output of a specific physical reader distinguishes both the old state and the external input. The fixed wire from that outlet enters a private setter line (or a dead-end); its label is not computed from the run by an observer. The theorem checks this operation for all finite state and input counts, not just a finite enumeration of examples.

The reconstruction is **at the expanded Fig. 3(b) basis**. The setter chains are structural recursions over physical reader bits, and every elementary write goes through `visit`. The routing table is a static wiring description. The module does not yet flatten every private setter into its own edge-duplicator network or produce a single global small-step proof for all the resulting sites. `compiler_sequence` is therefore a faithful semantic proof of the general construction at this intermediate interface, not a complete reconstruction of Cor. 2.10 at the Fig. 3(e) primitive level. It includes source partiality and output-order equivalence.

Previously checked UMC modules supply additional exact local results, independently rerun for this audit:

* [Fig. 12](../research/shared-toggle/lean/fig12/EdgeDuplicator.lean): `UMCFormal.EdgeDuplicator.route`, `firstIntermediates`, cuts and wrong initialization. This is the source's two-toggle-switch edge duplication around an arbitrary payload; not the simpler Fig. 9 set-line wrapper.
* [Fig. 15/12 composed](../research/shared-toggle/lean/fig12-15/MergedPayload.lean): `UMCFormal.MergedPayload.transition` and `noEarlyExit`. Four actual Fig. 3(e) S/L switches realize one read-and-toggle port and two separately addressed toggle lines, preserving the auxiliary pair at public exits. This is not yet a nondestructive switch with set-up/set-down inputs.

The module also reconstructs the Fig. 13 three-copy construction over the expanded-line interface. Each route visits the copies in series, flipping all three bits; one route branches at its designated site and its two outbound wires remain distinct afterward. This gives 5, 6, and 7 addressed toggle-line entrances for the three sites. Fig. 14 reads using a blind flip and then a branch flip (outlet labels reversed), and sets via a branch flip followed by an independently addressed restoration only when required. The source-level behavior is kernel-checked. The remaining obligation for a fully flattened S/L specialization of Cor. 2.10 is repeated Fig. 12 line duplication and explicit composition of its auxiliary states through the Fig. 13/14 and Fig. 9/21/22 expansions. The source branch-first/line-first labeling may be reflected; this reconstruction follows the published verbal series construction and does not assert a pixel-by-pixel transcription of every figure. The full published classification of the other unbounded gadgets and the QBF reduction are outside this module.

## Resource comparison: a falsifiable starting point

`readerBits_exact` counts m(k−1) retained reader bits, excluding the duplication overhead. For k=2, m reader copies, u distinct transition outlets invoking set-up and d invoking set-down, each bit requires one setter entrance per distinct outlet. Straight expansion by Fig. 9 adds max(u−1,0)+max(d−1,0) auxiliary basis switches per reader. If both setter directions occur, `binaryBasisCount_both` proves the resulting count m(u+d−1); `binaryBasisCount_bounds` supplies inclusive bounds when one direction may be absent. This is the count of the *literal unoptimized expansion* with a private path for every defined transition, not a lower bound for every implementation of Ani's theorem. Alternative sharing may reduce the count. For a complete binary-state table with m inputs and 2m distinct private setter paths, both directions used, this yields m(2m−1) basis switches. These are Fig. 3(b) basis switches, not S/L sites; the reduction of those sites to S/L and the transport count remain outstanding.

UMC's direct compiler has a different organization: a central stored bit and caller markers permit a linear number of S/L sites, 20n+1 for an n-state binary machine. Comparing this against the literal generic compiler is promising, but an exact apples-to-apples primitive count needs the Fig. 13–14 expansion and a full source table, including equivalent treatment of halts. Neither a universal primitive nor generic finite gadget simulation is new in UMC. The prior paper proves universality of a gadget basis (and finite-network PSPACE complexity), not by itself a fixed stored-program interpreter with unbounded tape or physical qualification.

## Verification

From repository root with Lean 4.24.0:

```sh
lean prior-art/Ani.lean
lean research/shared-toggle/lean/fig12/EdgeDuplicator.lean
lean research/shared-toggle/lean/fig12-15/MergedPayload.lean
```

All three were run successfully. The new module audits sixteen named theorem dependencies. Printed theorem dependencies contain only standard Lean axioms (`propext`, `Quot.sound`, `Classical.choice` where applicable), or no axioms. No `sorryAx`, custom axioms or physical claims are admitted.

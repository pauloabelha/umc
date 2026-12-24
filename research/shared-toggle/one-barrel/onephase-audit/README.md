# Separate phase-count lower bound, arbitrary stateless sorter routing

## Claim and limitations

`OnePhaseRoutes.arbitrarySortersAnyPhaseImpossible` eliminates *every*
generic Network with one joint-release barrel and exactly one control and helper,
at most the reachable data and phase levers (indices 0,1), arbitrary stateless
material-dependent sorters, fixed initial data-independent phase, all local
contact orders and finite progress (inverse Step accessibility). The control
must not arrive at D, the helper must never exit, and each control terminal
must be exit 2 with complemented data. No restriction on the outlets of D, no
fixed number of sorters or meetings, no assumed helper path, no constraint that
the helper avoids the phase lever. This is strictly stronger than the original
three-sorter six-site exclusion, which remains in the repository as a special
case and independent exhaustive corroboration. Unused additional levers can
be present, but are not reachable. The use of two initial stores fixes all
nondata bits, and unreachable state cannot affect any contact.

The three-sorter necessity still requires the direct-read D→L/R condition.
Together with the new phase-count obstruction, **the component counts
(1 barrel, 1 data lever, 3 sorters, 2 phase levers) are individually necessary
and simultaneously sufficient in that direct-read architecture**. In particular
four sorters with one phase lever cannot trade off the missing phase. No
mechanical realization, global toy component lower bound, or timing restricted
system is implied. Multi-mouth/coupled state, further barrels/tokens, stateful
sorters, material-dependent barrel outlets, and control visits to D are
different models.

## Structural proof

1. From actual Step accessibility and safety there is a terminal path. If
   control never reaches a lever the stateless path after its last release can
   run immediately after its first release, before the write. Thus control
   reaches P; its first approach must be a stateless path from the discharge.
2. Any terminal path ends with a stateless suffix after a discharge or a P
   visit. The discharge and phase-zero outlet cannot reach the through exit
   because that would allow premature control exit. Thus the phase-one outlet
   reaches through. The zero outlet must lead to B: if it returns to P,
   control could take its phase-one through path before any helper motion.
   Other terminal and D arrivals violate safety or correctness; an infinite
   sorter path violates accessibility.
3. Normalize the fixed initial phase label to zero. From both tokens at B,
   schedule control first to P and back to B. P now equals 1. Run helper
   alone until B; the helper may visit P and D. Accessibility forces a finite
   solo return, without assuming its route. If end phase is 0, repeat;
   if 1, stop just before the next release. Accessibility of the transitive
   closure forces termination of this process; the next control-first exit
   leaves data unchanged, hence terminal data is the complement of the
   initial bit.
4. Pair the complete sequence of solo helper paths for the opposite initial
   data with a run beginning at the final phase-one release just obtained.
   Hold control at discharge instead of B while helper follows each solo
   path: helper sees identical bits and own position, and its contacts are
   independent of the control's position as long as control is live. If
   helper leaves phase0, schedule control P0 back to B and re-release with
   phase1. If helper leaves phase1, schedule control P1 to through. This
   produces the opposite-input run's final data: the original bit, rather
   than its complement. Contradiction.
5. Swap P outlets and complement its bit to deal with fixed initial phase1.
   Relabeling commutes with actual Step, Reach and Acc.

The proof uses finite paths directly, not a total abstract map on unreachable
states. `check_return_maps.py` enumerates the 16 possible total macro maps as
a sanity check only. It is not a proof of the actual network theorem.

## Kernel proof map

| Obligation | Lean declaration |
|---|---|
| Terminal exists, no deadlock | OnePhaseRoutes.terminalAux |
| First P route from discharge | OnePhaseRoutes.firstPhaseRoute |
| Only candidate terminal source is P1 | OnePhaseRoutes.phaseOneExit |
| P0 returns to B | OnePhaseRoutes.phaseZeroBack |
| All three routes derived | OnePhaseRoutes.normalizedRoutes |
| Helper-only path terminates; P visits allowed | OnePhaseReplay.mustReturn |
| Same helper paths replayed with other control position | OnePhaseReplay.soloReplay |
| Exact finite-round pairing, transitive accessibility | OnePhaseReplay.paired |
| Contradiction under arbitrary sorters | OnePhaseReplay.normalizedImpossible |
| Both fixed phase labels | OnePhaseRoutes.arbitrarySortersAnyPhaseImpossible |

Full check.sh passed on Lean 4.24.0, with no sorry, admit, or custom axioms.
The printed dependencies are only propext, Classical.choice, Quot.sound.
The existing local all-order, finite counter and full interpreter replays
also passed. A separate AI proof critic inspected the actual declarations,
verified the stronger scope, and found no hidden schedule or phase assumption.
This is not external peer review.

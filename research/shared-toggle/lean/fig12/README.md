# Ani Fig. 12: duplicate a one-output edge without guessing its return

[Final TCS paper, Fig. 12 and §2.3.3](https://erikdemaine.org/papers/GadgetsIO_TCS/paper.pdf#page=16).
Fig. 16 is not the forward reduction from Fig. 15: Fig. 16 starts with an
already available nonmutating switch/toggle line. Fig. 12 is the forward
edge duplication for the paired toggle-switch mechanism.

Read Fig. 12 with A the upper left entry and B the lower left entry. U/L
are the upper/lower tunnels of the same auxiliary toggle-switch pair.
Outputs named by the old solid/dashed pose; each transit flips that pose.

| Source | Destination |
| --- | --- |
| A | payload tunnel |
| B | L |
| payload exit | U |
| U solid | L |
| U dashed | B public exit |
| L solid | payload tunnel |
| L dashed | A public exit |

From solid, A traverses payload, U then L, and B traverses L, payload then U.
Both run the payload once, return to their own output, and restore solid.
At the first two local steps neither caller is at a public exit. Thus the
contract applies inductively to any finite sequence of calls. The dashed
initialization does not refine the contract; it misroutes the first A.
Cuts on U-solid→L and L-solid→payload isolate different callers. A cut may
occur after the payload changed its state and does not imply rollback.

For the paper's next reduction, use as payload one tunnel of a different
paired switch whose two exits are merged to form a toggle line. Attach
the Fig. 12 duplicator to that merged tunnel, retaining the other
payload tunnel's two branch exits. At the contract level this now has a
toggle switch and two independently addressed lines sharing the payload
state. Fresh auxiliary state is physical storage, not a branch or helper
executed by an observer. It restores at all public exits. This Lean module
formalizes the exact duplication wiring for an arbitrary one-output
transition and does not flatten that substitution into the four
two-entrance physical primitives or prove the Fig. 13–14 constructions.
The abstract merges, routing and transport still need physical realizations.

Run `lake build` (Lean 4.24.0). All five results have empty axiom sets.

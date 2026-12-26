# Two phase levers are necessary in the direct-read normal form

**Scope.** One joint-release barrel B, one data alternator D, two direct
read sorters L/R, one additional material sorter X, and at most one
additional ordinary alternator P. D's outlets are L/R. L/R send control
to 0/1. The other seven destinations are unrestricted (internal sites
or 0/1/2). All schedules of individual contacts are permitted. Each
fresh T must terminate at exit 2 with the data complemented, without
control contacting D or the helper exiting. Initial phase is fixed
independently of the data bit. No prescribed tip count, helper contact
count, or exact return checkpoint.

The frozen [protocol](PROTOCOL.md) is commit b63a94a. Exhaustive search
has **zero survivors among 4,782,969 wirings**. This is stronger than the
earlier local coalescence screens, and independent of the specific
two-tip contract. The following short argument explains the result.

## Why a shared phase lever fails (hand proof)

Call the control marble c and the helper h. After release both occupy
the same destination. Consider only the two fresh T calls, one for
each initial D bit.

1. B cannot release at B (repeat forever), D (immediate unsafe control
   contact), L/R (immediate wrong control exit), or an external exit
   (helper loss). Its destination is X or P.
2. X's control outlet cannot be 2. If B releases to X, contact control
   there immediately, before any data change. If B releases to P,
   the first effective material discrimination, if any, must be X:
   before any discrimination, exchange the two labels in the neutral
   prefix. L/R cannot be first since their control outlets are wrong
   read exits; for the same reason an X control outlet to 2 violates
   the unchanged-data condition at first discrimination. If X is
   neutral and has outlet 2, helper and control both exit there, also
   impossible. A valid T needs a discriminator, by the neutral-prefix
   symmetry theorem in FirstDiscriminator.lean. Consequently any
   successful control exit 2 must come from P.
3. B cannot release to P. P must have an outlet to 2. If its initial
   outlet is 2, move control first and exit before changing D. If
   its other outlet is first, move control once, then helper at P:
   helper exits at 2. (If the first contact is already a bad terminal,
   the contract has already failed.) Therefore B releases to X.
4. X sends control to P. Sending it to B leaves control forever in
   B/X, sending it to X permits an immediate self-loop, and sending
   it to D, L/R or an exit fails safety/correctness. Thus move control
   first from X to P. Its initial outlet is not 2, because the helper
   has not moved and D is unchanged. Its other outlet must be 2.
   The first outlet must be B: D, L/R and terminals fail immediately
   and P/X allow control to revisit P and take 2 before helper moves.
   After this prefix c is waiting at B and P's next outlet is 2.
5. With c waiting at B, advance h until it reaches B. This solo
   traversal is mandatory, finite and cannot contact P (helper loss)
   or any exit. It starts at X. For either initial data bit it must
   complement that bit: after the resulting joint release, hold h
   at X and move c through X,P to exit 2. No other data changes occur.
   Thus the same solo helper traversal from X to B maps 0 to 1 and
   1 to 0; it never touches P. No other retained state exists.
6. Now choose the opposite schedule after the second release.
   Hold c at X while h performs that same solo traversal to B.
   The input bit is the complemented one, so h complements it
   again. Move c through X,P to exit 2. The original data bit is
   restored, contradicting T correctness.

The contradiction is a race, not a numerical delay issue: an
independent helper phase serves to distinguish the two releases.
A single shared blind alternator cannot implement this behavior
given these ports and the unrestricted schedule. The incumbent
seven-site room supplies precisely the missing second phase lever.
Combined with the three-sorter theorem, this is a seven-site
lower bound *in this direct-read architecture* (B+D+3 sorters+2
phase levers), with the incumbent as an ideal witness. This is not
a lower bound for all possible marble computers or all sorter
architectures. In particular it does not cover a sorter that also
retains a phase bit, distinct-material barrel outlets, alternative
read-port decoding, or systems with physical constraints on event
order. The proof is now kernel-checked, independently of the enumeration:
[PhaseRoutes.lean](../PhaseRoutes.lean), [PhaseRace.lean](../PhaseRace.lean).
The exact top-level theorem is `MarbleRoom.PhaseRoutes.anyFixedPhaseImpossible`.
It quantifies over every assignment of the seven free outlets and either
data-independent initial phase. Safety excludes control at D, control
exit 0/1 and helper exit. `TerminalWrite` requires the complemented bit
at every control terminal. Accessibility of the reversed actual `Step`
relation prohibits infinite schedules; the finite wiring closure and
`liveProgress` ensure there is no live deadlock. The only allowed transitions
are the joint release and local material-independent lever or material-sensitive
sorter contacts in `SorterNecessity.lean`. There is no assumed helper path
or fixed number of releases.

## Lean proof map

| Claim | Declaration |
|---|---|
| B can release only to X or P | `PhaseRoutes.dischargeCases` |
| Termination forces the helper to contact D | `PhaseRoutes.helperVisits` |
| X's control outlet is internal | `PhaseRoutes.xcInternal` |
| Some phase outlet must be 2 | `PhaseRoutes.pExit` |
| B releases to X, X sends control to P | `PhaseRoutes.dischargeX`, `PhaseRoutes.xcP` |
| The two P outlets are B then exit 2 | `PhaseRoutes.phaseRoutes` |
| These routes force the normalized network | `PhaseRoutes.forcedNetwork` |
| Accessibility forces helper return and solo paths lift to actual Steps | `PhaseRace.mustReturnAux`, `PhaseRace.soloReplay` |
| Helper's first return complements the data for either input | `PhaseRace.returnComplements` |
| Opposite schedule after the second release undoes the write | `PhaseRace.normalizedPhaseImpossible` |
| All seven-coordinate wirings excluded | `PhaseRoutes.sixSiteImpossible` |
| Both fixed initial phase labels covered by a transition involution | `PhaseRoutes.anyFixedPhaseImpossible` |

The phase relabeling theorem swaps P's two outlets and flips its retained bit
without changing any other storage or position. It transports actual steps,
finite traces and accessibility. The Lean proof is structural, not an
evaluation of 4.78 million search results. Run `../check.sh` from this
directory (with pinned Lean 4.24 on PATH); printed theorem dependencies
are limited to the standard Lean axioms.

## Executable corroboration

Two implementations exhaust all seven outlet coordinates in radix 9.
The coordinate order is B,Xc,Xh,Lh,Rh,P0,P1 (least significant first),
and the location alphabet B,D,L,R,X,P,exit0,exit1,exit2. The primary
uses DFS with gray/black marking. The verifier uses distinct state
encoding, separate transitions, two priority schedules, then explicit
reachable graph and sink elimination. It verifies the accept/reject
bit for every record, independently of the first observed failure class.
The failure categories depend on traversal order, not intrinsic classes.

| First encountered failure | Count |
| --- | ---: |
| Control contacts D | 673,542 |
| Helper exits | 1,670,037 |
| Wrong control exit | 1,628,734 |
| Wrong completed data | 140,918 |
| Deadlock | 0 |
| Cycle | 669,738 |
| Accepted | 0 |

The complete ordered per-wiring classification is in results.bin.gz
(one byte per wiring, zero=pass; categories 1–6 in table order).
Uncompressed SHA256:
64c2390bd451362122425b4671fd08709709774090a507507a8ef170c49aaf1d.
Compressed SHA256:
537ef09c2c5b4bb72098a707ba5701baa8a2432d26a6708ec8203703ba93353f.

Reproduction with C++17/gzip:

    g++ -std=c++17 -O3 -Wall -Wextra -Werror search.cpp -o /tmp/phase-search
    g++ -std=c++17 -O3 -Wall -Wextra -Werror verify.cpp -o /tmp/phase-verify
    /tmp/phase-search /tmp/phase.bin
    /tmp/phase-verify /tmp/phase.bin
    gzip -n -9 -c /tmp/phase.bin | cmp - results.bin.gz

The verifier reports 4,782,969 agreements and no accepted wiring.
The exact earlier S/T contract need not be evaluated: every candidate
fails even the weaker fresh-T necessary condition. No mechanical
qualification claimed.

## Corollary: seven sites even when sorter count varies

The missing six-site case with four or more sorters and no phase lever is now
excluded by `ControlPhase.controlLeverNecessary` and
`ControlPhase.noPhaseImpossible`. No matter how many stateless sorters exist,
a correct control terminal path must visit a nondata lever somewhere: otherwise
the suffix after the last joint release is purely stateless. Replay it after
the first release before any helper contact, leaving D unchanged. The theorem
uses the same actual Step relation. Combined with the previous three-sorter
bound and one-phase result, any six-site direct-read room is impossible.
A seven-site alternative with four sorters and one phase lever is not yet
excluded. The stock-kit geometry and the restriction to one barrel with
direct-read D outlets remain unchanged. Check.sh verifies the new declarations.

## Stronger result (24 Dec): no one-phase room with any number of sorters

The earlier argument did not cover a helper that revisits a shared phase lever
through additional material sorters. This gap is now closed by
[onephase-audit/README.md](../onephase-audit/README.md) and the generic
`OnePhaseRoutes.arbitrarySortersAnyPhaseImpossible`. Even arbitrary stateless
sorter wiring with only the two reachable levers D/P cannot meet the through
contract. This theorem does not require direct-read D outlets; the distinct
three-sorter lower bound still does. Their combination is a component-wise
minimum over the specified direct-read architecture. The previously checked
finite enumeration is unchanged and remains a special-case corroboration.

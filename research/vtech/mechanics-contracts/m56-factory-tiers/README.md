# M-56 factory fixture: preserve the vertical instance identity

27 December 2026. A source-plan reconstruction, not measured CAD or
physics. This extends the [factory observation fixture](../m56-factory-fixture/README.md)
and [T-04 projected arc screen](../m56-factory-arc/README.md).
The latter modeled the T-04 lower arc in isolation, not the handoff.

## The missing layer in the drawing

The relevant source is the [manufacturer French construction guide, PDF
pp.3–5, steps 3-2, 3-3, 3-4](https://www.marblerush.com/assets/images/mr/FRfre/items/1fb90a49-eed4-41a9-a29e-b2e127b01fd8/5yhyCIftHVBvLWC8I1IGeqLFxSmTIThxbrng3cBB.pdf#page=3).
Its complete PDF SHA-256 is in fixture.json. Examine the isometric
views across the three successive steps, not just the colored grid
overlay on the newest step.

- Step 3-2 installs B-01 at A3 and A5 with the gray T-06 between them
  at the lower tier; B-02 at B3 and B-01 at C3 are also visible.
- Step 3-3 installs *another* B-01 on top of each A3 and A5 block.
  The newly added T-02 orange turn attaches to their north sides.
  The M-56 yellow bar runs from the upper A3's south side to the
  newly added lower D3 B-01. Thus the two near blocks at the same
  plan cell A3 are distinct and their visible track axes are
  perpendicular. The two A5 blocks are likewise distinct.
- Step 3-4 connects T-04 lime curve to **lower A3's west side**, not
  upper A3's south-facing magnetic socket. Its other end is the
  lower C1 B-01. Lower C1, F1, F3 and D3 are joined by the depicted
  M-07, T-02 and T-06. The B3 and C3 blocks below the bar are
  retained as separate instances; their exact possible contact
  paths are not documented here.

The source-plan subassembly identifies ten block instances and seven
rail installations. It does not include all earlier/later build parts
or their transport paths; it does not prove which route the child
launches, which direction the ball travels, or where the ordinary ball
drops. A support tier means a visible stacked layer; it is not a
measurement of trough elevation. Mechanical mating and collision
geometry remain open.

## Discrete coordinates and the observation cut

Each B-01 block has a unique (column,row,tier) anchor. The checker uses
*twice* the plan coordinate of the edge midpoint solely to describe the
port face without fractions; the base lattice and component instances
are unchanged. Axes are inferred from the pictured adjacent rails.
The source projection of the M-56 mounting face displacement is
(0,+2) cells, upper tier to lower tier, not a measured strip length or
actual elevation difference. The T-04 displacement is (-1.5,+1.5)
between two distinct **lower-tier** faces (same as the prior arc
screen). The lower A3/A5 T-06 and D3/F3 T-06 each span one cell
between block faces; physical rail bed height is not supplied.

```text
UPPER A5 ---- T02 ---- UPPER A3 ---- M56 ---- LOWER D3
    :                       :                         |
  support                 support                    T06
    :                       :                         |
LOWER A5 ---- T06 ---- LOWER A3 ---- T04 ---- C1       F3
                                               |      |
                                              M07    T02
                                               |      |
                                               F1 ----+
```

The colon denotes stacked physical support, **not a declared
marble route**. This is an adjacency graph, deliberately without
traversal arrows. The specific magnetic/ordinary handoff is not
encoded as an edge until source or physical evidence supports it.

The checker removes F3 to model the observation cut *before* possible
reconvergence, then performs undirected reachability from A5 upper.
Even with undirected rails, the visible rail-only graph cannot reach
A3 lower at that cut. The far mount D3 lower is reachable in the
adjacency graph, which does not prove actual travel. The full
undirected graph can reach the lower side through F3, hence a final
downstream arrival cannot establish sorting.

All four combinations of treating the two stacking mates as
traversable are tested. The three with at least one fictitious
join make A3 lower reachable before F3. Flattening the two tiers to
a single XY node makes the same false-positive connection. This is a
counterexample **to the bookkeeping shortcut**, not proof the
physical toy lacks a route: the real ordinary-release interface may
be determined from the bar, stacked blocks or underlying pieces.

## Next physical experiment

Isolate the exact stack from steps 3-2/3-3 first. Observe an admitted
ordinary and magnetic ball from the same real upstream launch, with
A3 lower and D3 lower monitored separately. Determine whether/where
the ordinary ball transfers between tiers and the role of B3/C3.
Record all first crossings and settling. Measure orientation, the
mouth profile, clip geometry, height and exit envelope before
connecting a simulated T-04. Never align the ball artificially to a
collider chord, invent a drop chute, or label a housing as a channel
from its appearance. The eight-section plan-arc successes do not
resolve this missing inlet.

```sh
sha256sum -c SHA256SUMS
python3 check.py | diff - checks.txt
```

No physics, Lean, production renderer, or Gate 1A changes in this
evidence step. The magnetic sorter and L0 remain unqualified.

# Transport (T): exact source-path examples for the virtual booklet

Page 8 of the canonical 144-page Fixed Wiring edition defines T as the
composition of transport components with an unchanged inlet/outlet
contract. Its illustration is abstract, not a particular physical
placement. The new live window uses the following actual consecutive
occurrences of the existing Simple Loop candidate (no new geometry):

| Profile | Ordered source IDs | Semantic requests | Nominal physical receipts |
|---|---|---:|---:|
| Level | back-track, bend-3, return-track | 16/16 | 8/8 |
| Descending | ramp, bend-2, back-track | 16/16 | 0/1 (escaped) |
| Ascending | elevator, top-track, bend-1 | 16/16 | 8/8 |

All three have one inlet, one outlet, no retained logical data; the same
marble crosses each named child contact in the logical trace. Semantics
were checked 8 times each for B and C (48 total). The physics fixture
uses one nominal sphere and the same existing source placement and
contact models; it observes each ordered aperture in one world. Each
next request reuses the world and mechanism state, admits a sphere only
after a successful outlet, and stops if a passage fails. The descending
path's first nominal drop escapes; do not silently turn it into a passing
demo or claim the isolated ramp's result composes. No new receiving
geometry, force, fitted parameters or physics assignment were used.
These three examples are candidate physical simulations, not actual
stock-part dimensions or qualification.

Replay from repository root:
`node research/vtech/lab/evidence/booklet-transport-2027-01-02/replay.mjs | cmp - research/vtech/lab/evidence/booklet-transport-2027-01-02/results.jsonl`.
The output records ordered socket coordinates, semantic contact IDs,
material-preserving outputs, and physical outlet/time/failure receipts.
Both replays matched byte-for-byte.

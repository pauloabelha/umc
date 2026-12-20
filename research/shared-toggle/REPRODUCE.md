# Evidence guide

Prioritized next experiments and locked gates: [QUEUE.md](QUEUE.md).
This branch separates three questions: does the ideal wiring implement the
target, can a ball actually execute the local mechanism, and can enough such
pieces fit in a kit? Success in one column is not success in the others.

| Question | Best positive evidence | Limitation |
| --- | --- | --- |
| [One rocker and two approaches](transverse/README.md) | `Lanes.Bands.universal` and two centered 288-call collision screens | Staged entries, four independent catches or a custom collector, no stock fit |
| [Closed two-bit counter](counter-eight/README.md) | Eight increments from all four starts at 960 and 1920 Hz, with eight matched floor cuts | Separate CPU simulation fixture, one-inlet gates, nominal launches |
| Shared logical storage | Paired latch and six-copy nondestructive read in Lean; two-cell repeat write | Ideal wires only |
| [Fixed interpreter](universality/Full.lean) | `Seven.universal` and `Seven.finite_universal` establish termination and output for arbitrary binary machines on finite inscriptions | Extensible ideal line, relative tape output |
| [Direct compilation](universality/Direct.lean) | `Direct.universal` and `Direct.divergence` preserve the tape, absolute head and halting behavior | The transition table determines the wiring |
| [Stock-parts boundary](STOCK.md) | `SingleInlet.no_implementation` excludes a realization of the latch by independent visit-count routers | Direction-sensitive, timed and coupled mechanisms remain open |
| Unloaded single pocket actuation | `mechanics/pocket-clearance`: 16/18 flip, exit, and unloaded settle | Preloaded, two traps; no qualified fixed inlet |
| Common mechanical shaft | `mechanics/shared-shaft-write`: near-side loaded flip changes far-side read, 6/6 | Two fixture-supplied marbles; no unloaded write on this shaft |
| Lighter common shaft | `mechanics/shaft-light`: 10/18 release, later stable unloaded | 0/18 meet the prespecified read-time gate; eight remain captive |
| Powered transport | `mechanics/transport-audit`: 2 modeled stock-style laps | No docked writer, no retained identity after a merge |
| Terminal scan | `tag-final-pass` | Abstract pairing and halt count, not the actual Minsky tape-level bridge |
| Actual halt window | `terminal-bridge-next` | Pinned q3 scan preserves tape under its local window; see [the full proof](universality/README.md) for reachability on compiled inputs |
| Blind axle clearance | `t-gate-blind`, `t-gate-blind-slotted`, `t-gate-aperture-next` | Negative results under unaltered empty-preflight gate; no loaded qualification |
| External coupling | `t-gate-external-actuator` | Both empty sweeps pass; first 4/4 loaded branch attempts escape after a flip |
| Offset lateral guides | `t-gate-guide-isolation` | 32/32 read branches restored; 0/8 blind exits despite causal coupled flipping |
| Nominal two-port mechanism | `blind-collector-next` | 52/52 collision calls, 4/4 unloaded holds; external reentry only |
| Staged-inlet tolerance | `two-port-tolerance-next` | 468/468 loaded calls across nine frozen inputs; not production tolerance |
| Blind-to-ferry handoff | `blind-return-dock` | One powered transition with actual contacts; no closed return |
| Two independent ferry docks | `mirrored-return` | Both nominal blind lanes feed their own powered lift; no closed return |
| Conditional height budget | `lift-height-budget` | Actual port height and remaining gap; tandem handoff not yet tested |
| Tandem static preflight | `tandem-ferry-next` | Four fixed collider overlaps reject the input-matched pose before loading |
| Tandem with mechanical clearance | `tandem-spaced-next` | Clears geometry but stalls before the second rotor in tested trajectory |
| Practical cost | `coupled-bank-cost` and `shared-head-cost` explore where central storage or control could reduce replication | These are alternatives with new physical and routing obligations |
| Encoding search | `bus-cost-next` | Small exact ideal reduction with a worst-case transit penalty; no change to the proven cell |

For the [complete ideal proofs](universality/README.md), run from the
repository root with Lean 4.24.0 and Python 3.9 or newer. The second
command builds the separate switch correspondence and obstruction proofs.

```sh
python3 research/shared-toggle/universality/verify.py --jobs 3 --examples
(cd research/shared-toggle/lean && lake build)
(cd research/shared-toggle/transverse && python3 audit.py | cmp summary.json -)
```

For the simulator and earlier experiments, run from the repository root:

```sh
npm ci
npm test && npm run build
node examples/paired-toggle-switches.js AAB 0
node research/shared-toggle/counter/compiled-counter.mjs
python3 research/shared-toggle/q2-compiler/audit.py
python3 research/shared-toggle/minsky-array/experiment.py
python3 research/shared-toggle/minsky-array-terminal/terminal_array.py
```

The two array scripts are ideal-route regressions with finite visit caps.
The per-geometry READMEs pin the Rapier scripts, density and raw output.
Every negative result in the ledger keeps its original gate. Where a
large trace is omitted, its executable, complete per-trial receipts and
raw-trace checksum provide the replay. No physical build is claimed.

For Lean 4.24.0, start with the separate packages in `lean/`; each
has commands and proof boundaries. The full serialized Minsky cell
audit is in `minsky-cell-lean/`: `bash check.sh` runs the kernel
checks separately per arc. The optional native audit prints compiler
trust explicitly and is not used by the kernel theorem.

Tandem follow-up: [terminal contact replay](tandem-stall-contact/README.md),
[rejected preflight](tandem-edge-bridge/README.md),
[prospective exact preflight and loaded replay](tandem-exact-clearance/README.md),
and [solid/absent/sensor replays](tandem-plate-contact/README.md).

[Third lift: full receipts for a failed prefix qualification](third-ferry/README.md).

[Third-lift upstream timing isolation and checks against historical receipts](third-timing-audit/README.md).

[Ideal addressed read, shared continuation and same-address write-back](addressed-writeback/README.md).

[Conditional addressed write and causal old-value capture cut](conditional-writeback/README.md).

[Fourth-stage nominal geometry and failed assembly tolerance](fourth-return-preflight/README.md).

[Relief-cut join: axial fit replay, not return](keyed-relief-preflight/README.md).

[Relief-cut join: continuous combined translation screen](relief-cube-preflight/README.md).

[Pinned 7×4 table: three nonterminal source tag checkpoints](tag-cycle-invariant/README.md).

[Drop-in seat: two-ferry static and rotor-envelope screen](relief-seat-preflight/README.md).

[Orientation key and blocked shared datum: static preflight](registration-preflight/README.md).

[Short-word and halt boundary sweep](tag-boundaries/README.md).

[Singleton blank-ray certificates and Lean recurrence](tag-terminal-encoding/README.md).

[Custom common rail: material path and a cut](common-rail-preflight/README.md).

[q2 local guard obstruction and cues outside the window](terminal-guard-obstruction/README.md).

[Historical Minsky right-move parity fixtures](minsky-parity/README.md).

[Rejected solid rendering-as-housing](registered-housing/README.md).

[Arbitrary-counter source pass in Lean](minsky-parity-induction/README.md).

[Rear shaft and bearing interference witnesses](ferry-datum-audit/README.md).

[Arbitrary-counter parity separation and first-to-second seam in Lean](minsky-parity-second/README.md).

[Full write-zero, move-right source trace in Lean](minsky-parity-third/README.md).

[Nonzero-left interpreter re-entry checks](nonzero-left-interpreter/README.md).

[Rear retainer bore tolerance and exclusion checks](retainer-bore/README.md).

[Historical write-one, move-right source proof and two-write sweep](next-instruction/README.md).

[Fixed two-instruction fixture and continuation swap](linked-writes/README.md).

[Annular bearing-seat static failure and observer](datum-attachment/README.md).

[Leftward move under explicit right-first encoding: oracle and Lean](left-instruction/README.md).

[Actual linked halt and capacity control, archived capped encoding](linked-halt/README.md).

[Single source-macro kernel for both write bits](clean-source-lean/README.md).

[Clean build of eight Lake packages](lean-audit/README.md).

[Lossless return-energy bound including archived spin](direct-return/README.md).

[Negative control for append-only simulator registration](same-ball-prefix/README.md).

[Staged tall-tray transport and disabled-drive control](tall-lift/README.md).

[Reader lattice datum, staged test conditions and entry headroom](lift-dock-envelope/README.md).

For the tall tray's observer-only center-cell receipt and disabled
control, see [tall-lift-cell-audit](tall-lift-cell-audit/README.md).

Run `npm run test:semantic` for the organized headless contracts in
[the semantic test bench](../../tests/semantic/README.md). The optional
mutation replay checks that deliberate wrong branches, wire repair,
tie ordering, boundaries, and invalid passage ownership are caught.

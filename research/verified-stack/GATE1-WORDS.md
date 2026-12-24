# Gate 1 — proved word arithmetic and serial memory (open)

This is the continuation of [the initial native foundations](GATE1-EVIDENCE.md).
All statements here concern the ideal shared-switch and conditional native
one-barrel models unless explicitly stated otherwise.

## One physical register bank, not a host copy

The 108-site bit has now been extended to arbitrary positive widths in
[RegisterALUWord](../../prior-art/RegisterALUWord.lean),
[typed interface](../../prior-art/RegisterALUWordTyped.lean),
[native schedule](../../prior-art/RegisterALUWordNative.lean), and
[write then add](../../prior-art/RegisterALUWordBridge.lean). One ADD entry
traverses fixed carry rails through every digit. Per-bit external R/W
operates on the same actual retained state, including all marker restores.
Size = 108w; calls are exactly the sum of per-digit costs (48w–142w).
8,080 native operations include 6,160 whole additions and 3,277,838 ideal
visits; the exact exported wiring and all public entries at widths 1,2,4,8,32
match the executable builder. [Detailed receipts](evidence/gate1/shared-alu-word/REG-ALU-WORD.md).

The 208-site experiment adds nondestructive external access and actual
ADD/SUB/AND/OR/XOR routes. It merges the Boolean completion rail; consequently
its first word proof correctly composes only ADD/SUB, with per-digit logic
calls. Keep it as an intermediate comparison:
[RegisterLogicWordNative](../../prior-art/RegisterLogicWordNative.lean).
All 24 supported JS widths and all 2,796 typed public ports matched.

The 216-site design splits the actual writer-return contexts, providing
distinct AND/OR/XOR completion rails, one fixed graph for all five word
operations. [Full word](../../prior-art/RegisterLogicFullWord.lean),
[typed interface](../../prior-art/RegisterLogicFullWordTyped.lean) and
[native schedule](../../prior-art/RegisterLogicFullWordNative.lean).
The 220-site wrapper alternative was also executed: 12 added marker S/L
sites restore the Boolean caller identity. The re-synthesized 216-site
direct version saves four sites and wrapper scans, at a higher cost for
some XOR and SUB cases. This is an architectural comparison, not a global
minimality theorem.
[Five-operation word details](evidence/gate1/logic/REGISTER-LOGIC-FULL.md).

The native runtime now declares an explicit finite terminal domain, validates
every wire and keeps all output identities. The existing game still uses
default two terminals. Its full regression passed 24 moves, 387,408 literal
visits, 630 full memory boundaries and 38 five-schedule instruction replays.
The older ripple test explicitly declares its third failure terminal.
The [runtime branch](https://github.com/pauloabelha/umc/tree/ccd6c27fd25044a0f6f6c5f338052ef08dfae3a2/research/vtech/lab)
contains the exact corresponding code; no new app deployment is implied.

## Scalable but not optimized TreeRAM

[SerialGeneralNative](../../prior-art/SerialGeneralNative.lean) proves
literal LOAD/STORE for every positive width w and k address bits, with
valid retained address. [SerialAddressNative](../../prior-art/SerialAddressNative.lean)
proves each address-digit setter, with all unrelated retained state
preserved and a subsequent word transfer ready. These are actual typed
netlists and primitive event theorems, not a host memory operation.

* Each address decoder performs precisely 12k ideal calls to reach a word
  operation inlet.
* A complete word transfer costs w(12k+20)+10H ideal calls, where H is
  Hamming distance between original source and destination. It preserves
  the source and every unrelated cell, updates actual destination bits,
  and exits once. Charged modeled room contacts are 7×calls.
* There are 4w·2^k−2w sixteen-switch RegisterCells, hence 16(4w·2^k−2w)
  ideal switch sites and three outgoing wires per site.
* SET of depth d actually writes all 3w·2^d replicas of the digit; an
  unchanged value costs 8 calls per replica and a changed value 18.
  The sum for k separately completed setters is between
  24w(2^k−1) and 54w(2^k−1) calls. There is no hidden atomic address
  assignment or unproved full-address dispatcher.

The actual Lean-exported graph matched the independent implementation for
five shapes and 1,968 sampled operation executions, including repeated
SET→LOAD using the same state. The transfer proof is parametric; the
samples are not an exhaustive physical test.
[General RAM details](evidence/gate1/serial-general/SERIALRAMGENERAL.md) and
[setter details](evidence/gate1/serial-general/SERIALRAMGENERAL-SETTER.md).

A numerical consequence for the proposed 4 MiB capacity, k=20,w=32:

| Quantity | Exact model value or bound |
|---|---:|
| Logical payload bits | 33,554,432 |
| RegisterCells (including decoder and exterior cells) | 134,217,664 |
| Ideal S/L switches | 2,147,482,624 |
| Conditional active seven-site primitive count | 15,032,378,368 |
| Word transfer ideal switch calls | 8,320–8,640 |
| k separate address setters | 805,305,600–1,811,937,600 calls |

This is not the desired efficient 4 MiB CPU. A sparse software
representation cannot conceal these logical resource costs. The earlier
O(k+w) target remains open; the proved bound here is O(w(k+1)) for
transfer, and address replica updates are exponential. Geometry, rail
travel, lifts and stock-kit bill of materials are distinct.

### Address-service alternative

[SharedAddress4](../../prior-art/SharedAddress4.lean) implements one retained
data RegisterCell plus two real caller marker banks for four callers.
At four callers it uses the same 64 ideal sites as four replicated cells.
A SET takes 8/18 calls instead of four such writes; read caller i takes
36+12i. A full round of four reads therefore takes 216 versus 48 calls.
The symbolic [footprint](../../prior-art/SharedAddressTradeoff.lean) is
16+12m, smaller than 16m for m>4; timing for general m is not asserted by
the finite result. A changed-value update workload wins only on the
proved scoped round comparison when 168R<54U; unchanged updates require
168R<24U. The missing-twin negative control really fails.
[Tradeoff evidence](evidence/gate1/shared-address/SHARED-ADDRESS.md).
The alternative is not substituted into the baseline without a new
decoder composition and cost proof.

## Shared two-bit bus

[Bus](../../prior-art/Bus.lean) embeds the original 216-site 2-bit RegALU
word and 160 sites of the bounded serial RAM. It deliberately omits the
original exterior D cells: the physical B bits **are** the data interface.
136 additional marker sites preserve external/transfer callers and
command continuation, for 512 sites total. It exposes 19 operations
and 24 terminals. The fixed PROGRAM entry follows, with no relaunch or
state reset, LOAD → ADD0 → STORE → LOAD-back, explicitly discarding
carry as modulo two-bit arithmetic only at this program boundary.

A concrete witness (address1, M0=1, M1=2, A=3, B=0) visits the true RAM,
adds, writes M1=1, then reads both selected bits back into B=1. It takes
802 literal visits (401 S and 401 L) and 5614 charged room contacts.
All 512 retained bits and helper readiness are represented. A general
accepted-receipt [soundness/native theorem](../../prior-art/BusCheck.lean)
consumes the actual externally checked witness with exact native
schedule/debt accounting. All 9,728 bounded input/operation cases passed
executable Lean and independent primitive JS replay; this is **not**
a specialized kernel reduction of all cases. A direct chunk reduction
of the large witness was memory-killed; the failure is preserved.
Native 15,488 operations, 5,668 complete PROGRAMs, 4,744,542 literal
visits; actual contact-debt balance and negative controls pass.
[Detailed bus data and scope](evidence/gate1/bus/BUS.md).

This closes a bounded shared-storage integration experiment. It does not
claim the general RAM uses the 216-site full word ALU yet, a scalable
CPU, or stock physical construction.

## Acceptance still open

Next generalize the bounded shared storage bus to the required word widths, address depth and full operation set, including caller-return state and exact overhead. A successful
local or macro proof is not a CPU proof: PC, instruction dispatch,
branching, comparison flags, shifts, and a full compiled assembly
execution remain obligations. No Gate 2, GPU viewer redesign, or GPT-2
inference before the Marbly-8/32 gate closes.

## Integrated proof audit

The second Gate 1 integration now passes 240 Lake jobs, 288 locked sources,
5,269 theorem declarations and 104 explicit native dependency checks.
Zero sorrys/custom axioms. This follows an earlier clean foundation build
and subsequent incremental builds; it is not a new final clean Gate 1
closure. See [the integrated receipt](evidence/gate1/words-bus-240-receipt.txt).

The [complete executable replay](evidence/gate1/words-reproduction.txt)
passed. Re-run bash prior-art/replay-gate1-words.sh with the pinned VTech
lab path. The full bus witness and three deliberately corrupted variants
are checked by the actual Lean program, not by a JavaScript oracle.

Owner priority update: complete [Gate 1A Marbly-8](EXECUTION-GATES.md) first.
The memory optimizations and 32-bit generalization are deferred to 1B.

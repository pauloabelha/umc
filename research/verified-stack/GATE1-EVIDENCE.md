# Gate 1 — initial native building blocks (open)

Gate 0 remains passed under conditional VTech-Net semantics. Gate 1 is not
closed: the register, arithmetic, and bounded RAM proof interfaces must still
be joined in a word-level CPU. No stock mechanical geometry is assumed.

## 1. Parameterized bit-addressed registers

[RegisterCell](../../prior-art/RegisterCell.lean) gives an exact 16-site
circuit with a physical shared bit represented by three synchronized pairs.
READ returns old value on one of two outlets and restores the bit. W0/W1
either restore an unchanged writer or update the other two replicas via
literal wires. All auxiliary retained bits are restored. The 3 inputs and
4 exits are explicit and the typed elaboration is exact.

| Case | S calls | L calls | Charged room contacts |
|---|---:|---:|---:|
| Read | 6 | 6 | 84 |
| Write unchanged | 4 | 4 | 56 |
| Write changed | 9 | 9 | 126 |

[RegisterBank](../../prior-art/RegisterBank.lean) lifts primitive events
through disjoint bank offsets and proves exact untouched frame.
[RegisterBlueprint](../../prior-art/RegisterBlueprint.lean) exposes 3w inputs
and 4w outputs, 16w leaves, exact flattening, and all-admitted-schedule native
refinement for any selected bit of any positive width. It does not claim a
one-entry word operation or a word-level address decoder.

Runtime: 67,500 operations, 855,028 literal switches, including consecutive
128-call sequences at widths 1, 8, 32 and ten policies. Actual modeled
contacts 6,871,381 + end debt 3,398,928 = charged 5,985,196 + start debt
4,285,113. Every run balances independently. A severed READ wire is rejected.
[Register details](evidence/gate1/REG.md).

## 2. Arithmetic

[RippleBit](../../prior-art/RippleBit.lean) proves the exact local in-place
adder from the literal generated [34-site graph](../../prior-art/RippleBitBlueprint.lean).
A and B are retained pairs, input carry an inlet, output carry an outlet.
A is preserved; B becomes the low bit of A+B+c. Every auxiliary leaf is
restored. The exact per-bit count is 36+12c+2(A xor c) ideal visits, split
evenly between S and L. The charged native contact cost is seven times the
ideal call count, with residual helper debt carried across boundaries.

[RippleSeries](../../prior-art/RippleSeries.lean) proves first exit of the actual
parameterized flattened series, exact whole retained bank and arithmetic sum/
carry for every positive width. [RippleMeter](../../prior-art/RippleMeter.lean)
counts the actual entrance kinds and proves the exact sum of local costs;
36w ≤ calls ≤ 50w. [RippleTyped](../../prior-art/RippleTyped.lean) supplies
the exact typed carry interface and flattening. The required modeled room
contact charge is 7×calls by this ideal traversal proof. [RippleNative](../../prior-art/RippleNative.lean) lifts the actual meter-derived history through the native adapter for every admitted delay stream, preserving the entire matching residual state and exact contact-debt balance.

Bounded runtime testing: 10,920 exhaustive input cases at widths 1–6,
2,000 repeated width-8 calls (3,347,500 total visits), 384 conditional native
runs and 92,640 ideal calls. 621,914 executed contacts + 26,566 residual
debt = 648,480 required from rest. The broken-carry negative control fails.
The 34-site cell uses a distinct representation from the 16-site register;
there is no implicit host transfer between them. [Finite specimen details](evidence/gate1/RIPPLE-ALU.md) · [parametric proof](evidence/gate1/RIPPLE-WORD.md). The [runtime source](https://github.com/pauloabelha/umc/tree/0455c73635647d7bcb033577943e306c41b7d09e/research/vtech/lab) corresponds exactly to the Lean export for widths 1–24 (672 rows, 374,048 integers including every wire, entry and each initial operand unit vector).

A shared-register alternative now exists: [RegisterALU](../../prior-art/RegisterALU.lean)
physically embeds two exact RegCells and adds caller-return markers (108 sites).
It implements six external R/W operations and two ADD carry inputs over the
same stored A/B bits, with 32 kernel-checked cases and native schedule
refinement. 6,403 consecutive/repeated operations and 263,312 literal visits
were replayed, including write→add→read without resets and a severed ADD
wire. See [the shared-register bridge](evidence/gate1/shared-alu/REG-ALU.md).
The 108-site design is not minimal; unlike the 34-site standalone cell,
it exposes the additional shared R/W interface. Word-level integration
remains in progress.

## 3. Bounded random-access memory and information transport

[TreeRAM12](../../prior-art/TreeRAM12.lean) is a 54-site, 162-wire specimen with
one retained address bit, two two-bit words, four explicit return outlets,
and exact ready-state frame. Independent [cost proofs](../../prior-art/TreeRAM12Costs.lean)
and [cut interface](../../prior-art/TreeRAM12Interfaces.lean) check all 128
operations and starting states. READ is nondestructive; XOR-low, XOR-high,
and address toggle are genuine physical-model switch traversals. Full-word STORE in this wide-outlet specimen is not implemented; a separate serial design below closes that bounded operation.

READ costs 24+4(address+popcount(word)) calls; XOR-low 18+4 address,
XOR-high 28+4 address, and address toggle 30. The charged modeled room
contact budget is 7×calls. Merging four return outlets makes 00 and 01
indistinguishable under the same fixed caller; erasing the distinguishing
event is rejected. The runtime replay regenerates all wires and executes
the same primitive rule.

[Capacity](../../prior-art/TreeRAMCapacity.lean) and
[transport](../../prior-art/TreeRAMTransport.lean) formalize the scoped
constraints: a single departure carrying arbitrary w-bit data through
outlet identity alone requires at least 2^w outlets; a fixed-length
sequence of binary departures needs at least w observations. Binary retained
storage alone needs 33,554,432 switches for 4 MiB. Distinct designated word
cells reachable from a root in at most D unit neighbor hops require
2^k ≤ (2D+1)^3, conditional on the stated spatial model. This does not prove
a lower bound on switch calls from lattice distance. These results expose
why an O(k)-depth tree is not by itself a proof of an O(k+w) memory operation.
[RAM details](evidence/gate1/TREERAM12.md).

### Serial LOAD/STORE without a wide return outlet

[SerialRAMMetered](../../prior-art/SerialRAMMetered.lean) proves a separate
192-site, 576-wire circuit made of twelve exact RegisterCell instances.
A dynamically addressed LOAD or STORE copies two bits between selected
retained memory and a retained exterior register by two actual cut writes,
not by a host peek or an encoded whole-word return outlet. The two address
setters restore all six address copies. All 512 cases, each full retained
array, ordered cut and exact first exit are derived from checked
[macro-to-literal event composition](../../prior-art/SerialRAMMacro.lean),
and every admitted native schedule carries forward pending helper debt.
LOAD/STORE costs 64+10×Hamming(source,destination) ideal switch calls;
SETADDR costs 48 or 108. Each call has charged contact cost 7×its visits.
The first monolithic kernel proof ran out of memory (exit 137); the
compositional proof replaces it rather than weakening the gate. See
[serial evidence and scope](evidence/gate1/serial-ram/SERIALRAM12.md).

The bounded serial design avoids the exponential wide-output requirement.
General k,w and a logarithmic-depth decoder still need constructive
proof, as does connection to the full CPU. The proposed bit-serial
baseline might cost O(kw) logical visits; the desired O(k+w) remains
unestablished.

## Next acceptance obligation

Complete the word-level shared register/ALU/caller interface, then prove scalable LOAD/STORE with defined cut bandwidth,
address and return paths. Only then wire a Marbly-8 CPU and its assembled
programs. Keep transport distance, switch calls, charged contacts and
materialized storage separate. No implicit data copying or reset.

Run bash prior-art/replay-gate1.sh /path/to/VTech/research/vtech/lab
against the pinned laboratory source to regenerate all executable evidence.

## Integration acceptance (not Gate 1 closure)

A fresh full foundation build passed 193 jobs, 231 locked files, 3,839
theorems and 90 dependency checks. The subsequent integrated build including
the native ripple bridge, shared register arithmetic and serial RAM passed
203 jobs, 243 locked files, 4,018 theorems (both PriorArt and MarbleCore
namespaces) and 95 explicit dependency checks. Standard Lean axioms only;
no sorry. The complete runtime replay script passed against the pinned
VTech branch. See [clean foundation receipt](evidence/gate1/clean-foundations-receipt.txt),
[integrated receipt](evidence/gate1/integrated-receipt.txt), and
[combined replay](evidence/gate1/reproduction.txt).

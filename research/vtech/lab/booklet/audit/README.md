# Following an actual connection

Run `bash research/vtech/lab/booklet/audit/verify.sh` from the repository root
with Node 24, Lean 4.24.0 and gzip. It reproduces and checks the four receipts
under [evidence](evidence). All times below are counts of semantic contacts.
A helper with one or two contacts outstanding is a valid reusable state.
No mechanical settling time follows from these counts.

## Where the request survives the merge

The [room template](../../../papers/umc-course/engine/room-topology.mjs)
gives each instance seven active sites and five passive mergers. For example,
the data inlet of room 2 is `2/D.in`. The [executor](leaf-net.mjs) takes
an outlet from the device under the marble and follows the declared links,
including the merger sockets. An observer receives copies of the before and
after states, the route IDs and any entrance links.

| Entry | Arrival at merge4 | What happens after the same D tips |
| --- | --- | --- |
| Branch S | Control marble C enters from S.out | S0 or S1 sends C to the corresponding branch exit. |
| Blind L | Normal marble B enters from H.data | S0 or S1 returns B to the barrel, where C must meet it again. |

The merge erases the inlet. The material of the travelling marble survives.
D stores only the data. The two phase rockers retain which meeting is next.
On the second release the control phase rocker sends C to Lexit. B may still
be returning via X and H. In the proof's device IDs, **B** names the barrel
and **C** names a phase rocker. The receipt writes device and marble separately.
For example `D/B` means the normal marble visits the data rocker.

On the six-switch board, INC first enters A.V Blind and then A.U Branch.
DECJZ first enters A.U Blind and then A.V Branch. This order selects which
member of the pair can branch. At the public exit both copies of each digit
agree and both auxiliary poses are zero. The same wiring serves a second
request, including another request of the same kind.

## Checks and limits

- [Boards.lean](Boards.lean) proves the nine direct ideal contracts,
  arbitrary repeated Loop laps, failure when either return is cut, and
  arbitrary sequences of INC and DECJZ on the six-switch board. The last
  theorem passes the full outgoing store into the next call. The 12
  declarations use at most propositional extensionality.
  [test-boards.mjs](test-boards.mjs) compiles 76 additional Lean examples
  from the 38 direct inputs. They check the literal wires, initial store,
  entry, observed crossing count as a fuel bound, first exit and final store.
- [test-leaf-net.mjs](test-leaf-net.mjs) compares 196,608 priority streams
  against the independent pinned room transition, with 560 distinct traces.
  A prior Blind visit produces every delayed starting state. Deleting each
  of the 20 local routes separately stops a recorded trace.
- [test-crossings.mjs](test-crossings.mjs) checks 126 inputs under three
  schedules. It compares source execution with the ISA, the ISA with every
  UMC instruction boundary including scratch and ROM, and UMC with the leaf
  network after each crossing. Jump has its own forward-control witness.
  Each compiled body runs twice. After HALT only the external control token
  returns to entry, so an already consumed loop count stays zero.
  [relaunch.mjs](relaunch.mjs) checks the independently retained source
  variables before re-entry. No program is inferred from a direct board.
  The receipt records 1,656 admissions, 2,319 instructions, 289,320 crossings,
  1,970,043 contacts and 48,597 outstanding contacts. The 8,432 cuts cover
  all observed board outputs once per circuit, including all 55 usable direct
  outputs. Unexercised general CPU wiring lies outside this count. To save
  every individual event, run `node test-crossings.mjs --events > runs.json 2> events.jsonl`
  from this directory.
- [test-mixed.mjs](test-mixed.mjs) runs every length-12 operation word on
  both shared registers from every input under all three schedules. The
  98,304 chains comprise 1,179,648 requests, including 438,204 admissions
  with pending helpers. The receipt includes the full store, stages and
  measured contact deltas of a sample chain under each policy.

The local device rules are conditional. Mechanical closure still needs a
measured mixed-pair release and re-arm on M-18, complete separation and
capture at all three M-56 sites, retained M-08 transitions with both
materials, and continuous supported paths through all five mergers, the
helper return and every inter-room transfer. The compiler's geometry gate
reports these obligations for each program. No physical passage is inferred
from semantic success.

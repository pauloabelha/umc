# Independent Marbly-8 audit

The independent review did not modify the CPU source. The replay script takes the pinned laboratory path and a generated fixture output directory.
That script checks every opcode and all 256 arguments at PC 0 and PC 15,
and both D=0 and D=128 on JNZD. It independently constructs full expected
retained state, including exact RegCell banks and RAM address/memory replicas.
It checks all 8,575 original ALU internal wire destinations against the verified
364-site word graph; 161 boundary links are wired to the CPU caller-return banks.
Result: 8,704 cases, 23,276,276 switch visits, 3,584 explicit overflow faults
and 512 taken JNZD. All passed; all eight one-hot nonzero D values branch.
Malformed byte/register guards were corrected by the worker during this review;
seven malformed cases now reject.

## Initial snapshot counterexamples (resolved or scoped as described below)

1. Actual final-slot fallthrough is FAULT (-3), not HALT (-2). The current
   checked abstract State represents fallthrough as pc=some 16, while readState
   returns none for negative cursors. Existing FullImportCheck.checkpoint
   also deliberately excludes fault. `overflow.json` (PC15 LDIB 173) walks
   correctly to fault with B=173 and is rejected by CheckMarbly8 observedSpec.
   This is a limitation of the successful/finite-safe receipt domain, rather
   than an unsafe acceptance. A fault-aware observer should distinguish
   normal program termination, capacity exhaustion, and malformed control.
2. A true generated ready-bank invariant cannot be inferred from the current
   external artifact template alone. Starting with receipt56 (HALT), flipped
   untouched non-owned ALU marker site32 0->1 in the layout.template and both
   endpoint arrays. `bad-marker-layout.json` and `bad-marker-receipt.json`
   are accepted by the checker (32 actual crossings). The replay and ISA
   equality remain true relative to the supplied template; stronger wording
   "full ready state" is misleading without independent template/topology
   validation against the pinned generator. Exact artifact hashes and original
   templates should be bound for a specific demo.
3. `empty-chain.json` is accepted as 0 connected instructions. This is correct
   for prefix validation and is not a complete-run theorem. A named program
   certificate needs a nonempty chain, exact external ROM and starting data,
   first PC0, successful last HALT, and expected final outputs.
4. No host semantic computation in the actual instruction walk found:
   instruction() only executes one S/L crossing, increments counters and
   stops at an actual PC/terminal. ROM copies are physically retained read
   pairs; move, immediate load and decrement are elaborated into fixed call
   and continuation graph. ADD/SUB share actual A/B storage with external R/W.
   RAM address and data are retained RegCells. Decoded ROM/program identity
   and canonical template come from declared observation layout, not a
   universal all-ROM proof.
5. Only ADD/SUB of the new shared ALU are currently called by CPU; JNZD
   explicitly scans D through real read rails. Other flag and shift modes
   exist in the graph but are wired to fault at CPU boundary. CPU does not
   yet expose all 15 ALU modes, flags Z/C/N as retained architecture or
   arbitrary compiler-generated software.
6. 8-slot runtime variant is supported by generator but formal observation
   checker currently fixes the 16-slot and RAM geometry. Address and branch
   immediates intentionally use low 4 bits for this finite prototype.
   Distinguish this design from an unbounded architectural specification.

Conclusion: strong honest interpreter-free physical-graph witness and
translation validation for the pinned finite program/receipts. Not a proof
of all legal Marbly-8 programs nor completion on all states, verified generic
controller synthesis, stock VTech realization, or closure of the full original
Gate1 including 32-bit scaling.

## Final strengthened snapshot regression

The worker corrected the readiness and complete-run weaknesses rather than
weakening acceptance. Pinned Lean source SHA256
39bda6d3b6d40de7fb098c706453b40b19a8f7badf50b3fca64cf2d33a160d7d;
CLI 1a14f9dcb4126e9a67d60929a1324f59cdda8156053cdf24899b5d19b0425efc;
runtime ccdbb691b4529b1f7f9b59ef6838d30a2498fa835e2c037413cf23ee25bae917.
Graph SHA256 de4ae9bb40b9ee467c1cd332b0e7cabb430009f3720557ee31358f6e285aa8aa;
layout 9d65c07e61fe5292e61a3d34abcb5855901528b42018b5abf6380088eb6a4f68.
Receipt chain d6acd2c0438960861b6ec02ed748f75ac527f65fe41a311a25b20f80494efce5.

Independent final runtime rerun reproduces 8,704 cases and 23,276,276 visits.
All six negative fixtures reject under the strengthened CLI:
- empty chain,
- modified initial A,
- wrong final B,
- consistently modified unused ROM high bit at slot15 throughout the entire chain,
- untouched marker template/state spoof,
- real PC15 overflow submitted as a successful receipt.

The checker now fixes the generated marker ready bank (and recognizes all
caller markers by local wiring) and uses named Fibonacci endpoints: complete
16-word ROM, zero initial registers/RAM, start PC0, 57 steps, exact terminal
registers/RAM and genuine HALT. Fault is explicit in readState and deliberately
outside successful checkpoints. Individual valid finite-prefix claims still
do not imply arbitrary-program correctness.

Independent final positive check also completed successfully:
57 full canonical instruction receipts accepted from exact declared initial
ROM/state, B=89 and mem[13]=89 with actual HALT. See final-checker.log.

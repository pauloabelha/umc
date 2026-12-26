# Gate 1A: DECD structural proof

The proof does not trust a CPU instruction result, finite trace enumeration, or host arithmetic to steer the marble.

- DecdBody: modular arithmetic on least-significant-first digit lists; ripple_meter is inductive over actual composed digit contracts and preserves the CPU checkpoint boundary.
- WriteGroup: write_group_segment derives the caller arm, register write, marker scan/clear with exact cost and arbitrary unrelated retained frame.
- DecdStage: stage_local combines physical read and write call contracts for one borrow stage from checkStage, plus initialized marker storage. It keeps the rest of D, every other register, ROM and unrelated caller state.
- Marbly8Decd: decd_uniform uses certified path checks, four-bit opcode fetch, eight digit stages and exact fallthrough/fault. The first architectural boundary excludes every intervening checkpoint. PC15 mutates D then exits fault, not HALT.
- DecdCanonical: canonical_split proves the actual symbolic loader initialization of D and caller markers for arbitrary ROM and source state; canonical_endpoint proves every source-owned D datum is updated, every other datum exactly retained. canonical_isa_decd bridges to actual Marbly8Checked.step; canonical_decd_native gives all-schedule downstream contact/debt balance.
- DecdHonestyProgress: decd_honesty_progress uses the common CPU predicate and legal state domain.

Checked 16 PCs (128 ripple stages), actual 37,568-site graph; exact static routes, including all 4 physical RegCell outputs; marker regions checked for absence of architectural checkpoints. A deliberately wrong zero continuation was rejected. Scope: abstract S/L and asynchronous one-barrel semantics, not stock-kit geometry or physical test.

All theorem modules compiled with warningAsError; principal theorem axioms only [propext, Classical.choice, Quot.sound]. Static certificate tests were executed separately; theorem hypotheses are explicit Boolean checker success, not an assumed external result.

Prerequisites: existing integrated prior-art + ROMReader/ROMPath/FrameAt/QuietSegment/ReadGroup/Dispatcher/Marbly8Canonical/Marbly8UniformBase. Export script operates on exact groups exported from full wire-checked generator and frozen fetch paths. The static witness is not an execution trace.

Independent literal interpreter regression: 4096 DECD operand/PC cases, all full retained images, first PC/fault and meter matched; 3,803,072 actual crossings. This test is supplementary, not the inductive proof.

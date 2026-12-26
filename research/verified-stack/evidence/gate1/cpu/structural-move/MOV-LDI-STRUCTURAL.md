# Structural uniform proof of Marbly-8 MOV/LDI

Pinned final CPU artifact: circuit SHA256 de4ae9bb40b9ee467c1cd332b0e7cabb430009f3720557ee31358f6e285aa8aa; layout 9d65c07e61fe5292e61a3d34abcb5855901528b42018b5abf6380088eb6a4f68.
No CPU source edits. The temporary projected-builder.mjs is an instrumented
copy with only metadata exports added; export-groups.mjs compares every
one of the 112,704 wire destinations and all PC entry addresses with
the literal final circuit. It emits register-groups.json (96 active
register groups) and mov-ldi-plans.json (128 PC/op pairs, 1,024 actual bit
stages). Static metadata contains no runtime values or oracle trace.

## Lean proof modules (4.24, warnings as errors)

* CPUFramedSlice: exact literal contiguous site slice; arbitrary left/right
  state including active ancestor caller markers. CPUStateFrame proves
  decomposition of two disjoint actual regions.
* CPUReadCallProjected / CPUWriteCallSegment: actual arm, read/write,
  scan and clear marker bank phases, real continuation result rails,
  exact S/L counts, all proper-prefix architectural checkpoints excluded.
  Uses gate0 QuietSegment. No cloning data storage.
* CPUStaticGroup: static_read/static_write verify physical bank and data
  topology, actual return maps, shared site type and quiet intervals.
  Supports full 364-site ALU digit or raw 16-site RegCell.
* CPUCanonicalGroup: canonical_read arbitrary logical State remains
  unchanged; canonical_write updates exactly one bit in one canonical
  register as writeBit. Symbolic ownership excludes unintended state
  changes; full A/B digit and marker template checked. All four registers.
* CPUMoveBody: arg_segment, bit_segment, prefix_segment, body_segment.
  Immediate bits use actual ROM read segments; every source bit follows
  an actual output rail to the matching physical write call. Eight bit
  stages compose by induction, preserving original source. Legal byte
  inputs imply final destination equals full source byte, no other
  data changes. Five MOV and three LDI modes.
* CPUMoveStaticCache: fastBody_sound proves the optimized static checker
  implies full bodyCheck. Cache verifies repeated static group topology
  and symbolic readiness/ownership once; stores no runtime outputs.
* Marbly8MoveUniform: move_honesty_progress combines checked actual fetch
  and body certificates, exact ISA state, positive first observed
  architectural boundary and meter. All legal byte/ROM/RAM values,
  including last-slot capacity distinct from HALT. Common dispatcher
  lifts proof-derived meters to native VTech-Net schedules.

Validation: 96 static register group contracts and all 128 body plans
passed executable Lean CheckCPUMoveBody (90.7 s). Five deliberately wrong
source/caller/continuation/reader/physical data-return negative fixtures
reject. No exhaustive register or memory data-state enumeration.
Other opcodes and physical geometry separate.

Run from a checkout/staging folder containing the static files:
  lean --run CheckCPUMoveBody.lean circuit.json layout.json register-groups.json mov-ldi-plans.json 0 128
  lean --run CheckCPUMoveNegatives.lean circuit.json layout.json register-groups.json mov-ldi-plans.json

Dependencies from integrated prior-art: ROMReader, CPUCheckpointSegment,
FrameAt, QuietSegment, ReadMarker/CallMarker, ReadMux/CallMux,
RegisterFlagLogic/RegisterFlagWord, Marbly8Canonical, Marbly8Halt,
Marbly8UniformBase (with Dispatcher and Marbly8CanonicalPaths).

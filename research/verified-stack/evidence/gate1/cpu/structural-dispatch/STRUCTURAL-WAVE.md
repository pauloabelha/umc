# Gate1A structural controller wave

This wave derives real per-step contracts, not from accepted runtime
receipts. It covers canonical arbitrary legal HALT/JMP/JNZ states.
Other bodies and the all-opcode theorem remain separate obligations.
No new CPU topology; exact original 37,568-site graph and pinned ROM
layout. Conditional native VTech-Net only, no stock geometry.

* `ROMPath`: meter/quiet prefix induction for arbitrary actual readonly
  decoder path. `Marbly8Fetch`: exact four-reader opcode fetch from all
  PC roots to actual body entry; 32 visits, 16 each S/L; no intermediate
  PC. `Marbly8JMP`: eight-reader opcode+target path, first positive PC
  checkpoint, exact 64 visits and charge448; all schedules native proof.
  Actual 256 fetch paths and 256 JMP PC×target paths structurally checked.
* `FrameAt`: exact contiguous actual region certificate preserving
  arbitrary earlier/later sites, fixed outgoing remaps and unrelated
  state. `QuietSegment`: derived local meter and all proper prefixes
  outside architecture checkpoints, compositional `seg_append`.
* `ReadGroup`: arbitrary-count actual common RegCell and two contiguous
  caller marker banks (same data and no duplication); arm both, read
  actual data, scan result bank and clear twin, restore full store. Cost
  36+12(n−1−i), exact equal S/L; `read_group_segment` checks quiet regions.
* `Marbly8JNZ`: first nonzero D bit selects true rail, otherwise next
  actual shared D read, all-zero goes to next PC or capacity FAULT. Taken
  branch traverses actual four-reader arg decoder. Structural all eight
  D groups (each 32 callers) and all PC branches passed: 16 PCs ×16 arg
  paths, both real rails per read context. `scan_body`, `branch_uniform`,
  `branch_arg` are proofs from static structures + local ready states.
* `Dispatcher`: `dispatch` composes actual opcode fetch and proved body
  `QuietSegment.Segment`; no intermediate PC/fault, separate true HALT
  and post-effect capacity. `dispatch_native` derives explicit receipt
  and all-schedule native refinement + exact raw/charged/debt accounting.
* `Marbly8UniformBase`: independent ISA `Legal`, equivalence to
  `Marbly8ISALegal`, canonical physical `representation`, and explicit
  `Outcome`. `HonestyProgress` is actual first positive CPU checkpoint
  and exact meter to canonical ISA step. `halt_honesty_progress`,
  `jump_honesty_progress`, `branch_honesty_progress` discharge this for
  any legal ROM/source state via deterministic static path/group checks
  and source-ready lemmas from `Marbly8CanonicalPaths`. No dynamic
  receipt premise. Native lifting `native_of_honesty_progress` derives
  receipt and S/L meter for all schedules and matching helper residue.

All module axiom audits standard only, no sorry. Uniform statement for
all 16 opcodes is NOT claimed: remaining arithmetic, data transfer,
LDI, DEC, LOAD/STORE and top-level certificate selection under work.
No generic accelerated CPU or later Gate1B accepted by this package.

## Reproduce

Add library roots (not CLI mains): ROMPath, Marbly8Fetch, Marbly8JMP,
FrameAt, QuietSegment, ReadGroup, Dispatcher, Marbly8JNZ,
Marbly8UniformBase. Dependencies earlier structural HALT roots
ROMReader and Marbly8Halt; frozen CallMarker, CallMux, CallMuxTyped,
ReadMarker and ReadMux; prior RegisterCell/RegisterALUWordNative;
FullImportCheck, Marbly8Checked; canonical worker Marbly8CanonicalPaths
and root Marbly8ISALegal. Compile with Lean 4.24/lake build.

The tiny caller-metadata.patch exposes construction-time group info
without changing any wires or PC entries. Apply to the existing lab
marbly8.mjs, then run export-caller-metadata.mjs. The exporter checks
both fixed graph and entry arrays equal to generated pinned artifacts.
No duplicate CPU source needed. This exports 108 groups incl actual
caller start/return rails; `callers.json` regenerated, not committed.

    node export-caller-metadata.mjs certificates/circuit.json callers.json
    node export-decode-paths.mjs certificates/circuit.json certificates/layout.json .
    node export-D-groups.mjs certificates/circuit.json certificates/layout.json callers.json fetch-paths.json .
    lean --run CheckMarbly8Decode.lean certificates/circuit.json certificates/layout.json fetch-paths.json jump-paths.json
    lean --run CheckMarbly8JNZ.lean certificates/circuit.json certificates/layout.json D-groups.json branches.json

The 4 static JSON certs contain only physical site IDs, actual result
ports and source ROM-bit selections, not dynamic states or traces.
Actual independent checks accept all paths on the immutable source
artifact. JNZ check ran 138.2s, exact actual hook region/group shapes.

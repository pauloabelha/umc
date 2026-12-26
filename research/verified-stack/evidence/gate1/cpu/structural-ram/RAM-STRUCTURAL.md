# Gate1A RAM structural progress (Marbly-8 frozen CPU)

Scope: actual frozen CPU graph, no original stock physical claims, no
new 32-bit optimization. No accepted full trace premise is used by the
structural progress theorems. They require checked finite static
wires/ports/layout and legal READY retained states.

## Module sequence and theorem index

1. RegionEmbedding.lean — arbitrary injective site relocation into a
   real global circuit, exact static wire mapping. meter_lift gives
   exact S/L counts and outside region frame; meter_lift_visits gives
   all proper prefixes in the actual relocated site image.
2. CheckedRegion.lean — executable contiguous exact-wire slice check
   implies RegionEmbedding; run, run_visits, slice_frame, slice_from_points.
3. RAMRegions.lean — checked 488 actual RAM RegCell regions, 8 actual
   FlagLogic digit regions, B marker read/write banks and outer banks.
   All checked against independently verified local circuits. SafeSite
   actual prefix area is site<10976 or site>=15904 (not ROM).
4. RAMBodyBlocks.lean / CallerBody.lean — local arbitrary READY
   RegCell/FlagLogic and marker arm, scan, twin-clear executable body
   theorems with exact global frame and actual visited region.
5. BWriteCall.lean / BReadCall.lean — full uniform shared B calls for
   arbitrary digit, legal caller index, old A/B. Actual marker set,
   FlagLogic external B operation, return via observed output, restore
   markers. read_call and write_call prove exact progress and frame,
   plus safe prefix footprint. Exact local half cost: read
   30+6(n−1−j), write 3+FlagLogic.perKind+(4(n−1−j)+1).
6. RAMDecoderBody.lean — decoder_general_cpu: actual address path of
   four nondestructive RegCell reads = 48 visits, precise selected
   operation, entire state restored, path safe. Arbitrary ready address.
7. LoadBitBody.lean / StoreBitBody.lean — actual data transport using
   B callback index0, selected true decoder context, actual write
   destination, all-state exact local progress and frame; safe prefix.
8. WordReady.lean — metadata-checked disjointness and complete
   word READY preservation across individual bits.
9. LoadWordBody.lean / StoreWordBody.lean — all eight bits by induction,
   actual next control continuation each time; exact meter count
   existentially constructed from per-bit counts, no claimed closed
   optimal timing bound. LOAD changes actual B word, RAM preserved;
   STORE sets selected row, A/B/markers preserved and all other state
   unchanged. Entire path safe.
10. AddressBody.lean — set_address_cpu actual physical setter chain
    writes all 24*2^d address replicas, coherent new AddressReady,
    exact count, memory/B/outer markers untouched; safe prefix.
11. CommandBody.lean — wrap_body and wrap_spec_visits actual outer
    one-output command caller arm/body/return, no intermediate reset,
    restored exact marker, arbitrary caller continuation including
    FAULT with the new retained state preserved.
12. RAMQuiet.lean — checked actual PC entries in ROM region and
    segment_of_visits (every actual proper prefix is not a checkpoint).
13. CommandStatic.lean — check all ten actual command groups (LOAD,
    STORE, eight SET d,v) against physical entry/completion exits and
    disjoint caller frames.
14. CanonicalRAMCommand.lean — load_command, set_command: full
    canonical actual command progress, QuietSegment, actual caller
    continuation and entire canonical final state. Imports
    Marbly8CanonicalCommand (canonical agent). STORE wrapper separately
    in Marbly8CanonicalSTORE.lean from canonical agent.

## Actual replay of all static premises

CheckRAMRegions.lean accepts frozen generated CPU compact/layout,
ram-projection.json and observational callers.json (same original
CPU graph). Accepts every region, shared caller/bit link, pairwise
word disjointness, all ten outer commands and checked ROM quiet area.
Mutation callers.json group B0R callers[0].next[0] := next[1] rejected
as Failed B caller group 0. This falsifies a real misrouted return
link; no trace needed. Don't commit generated JSON; regenerate from
frozen CPU builder and observational metadata exporter.

Lean 4.24 warningAsError, no sorry/custom axioms. Final source files
and exact generated input hashes indexed in accompanying SHA256SUMS
and INPUT-SHA256SUMS. Build modules in order above with pinned existing
dependencies; run CheckRAMRegions.lean with arguments
circuit.json layout.json ram-projection.json callers.json.

Remaining integration (not claimed here): top-level ISA fetch and
four ROM argument-selected setters + LOAD/STORE command sequence,
actual instruction next PC or capacity/fault. Gate0 worker owns that
static control-path checker and all16 theorem. No geometric placement
or hardware claim.

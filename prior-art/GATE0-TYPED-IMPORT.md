# Typed elaboration and actual CPU imports — Gate 0.1

The fixed S/L leaf, typed child ports and boundary links form a recursive
blueprint. No child can claim another child's retained state. The
left-to-right leaf numbering is an instance identity; a boundary wrapper
does not allocate a new leaf and is transparent in the ownership tree.
Feedback may revisit an existing leaf, never duplicate it.

**TypedElaboration**: the direct hierarchical step descends/ascends through
typed interface links; the table executor uses the elaborated flat wire
list. `flatten_event` proves equality of each event with all state and
next-port fields. `flatten_sound` extends this to the ordered expansion
of any recursive receipt; `blueprint_first` consumes a checked scoped
receipt and yields the actual deterministic first exit and literal
hierarchical replay. `flatten_valid` proves ports in range, legal
component table and complete wiring; `hierarchy_valid` proves unique
ownership with exactly the flat-site coverage. The existing scoped
checker enforces first-exit behavior and strictly descending call paths.

**FlatImport**: every nonempty finite well-typed S/L netlist has a
constructively generated hierarchy. First expose every leaf input and
output in a balanced binary tree; then close the original static wires
through a structural boundary adapter. Child maps are typed Fin values.
Proofs `combineExpose` and `balancedExpose` derive the numerical
port correspondence. `flatten_import` proves exact equality (all sites
in order, leaf table, every wire, exit count) for any valid input.
`importCircuit_exact` proves an accepted untyped finite import
round-trips. This recovers a correct hierarchy for arbitrary flat
input, not the original source-level logical grouping. The top
adapter is static routing, not a controller, and adds no physical sites.

**Actual artifact**: the exact CPU generator from commit
65475cf500e14c57034f4ea200ef85757c41625a and these exact source blobs
were used:
- `bit-cpu.mjs` 41c169ecbbab2b1f8ec10c1c843b61a13770d23e
- `sl-network.mjs` ca5e8c4bd43fdffbeae4799439e4bd3259179c02
- `assemblyc.mjs` 29a881c2bc23a30de3c8be3682ffeb3a1685cc48

`FlatImportFixture.lean` imports a 136-site actual 2-bit/2-slot CPU
graph as ordinary JSON data. The kernel reduces its `validSL` check
and length (no axioms); the parametric theorem supplies a specialized
`smallCPU_roundTrip`. The imported firm graph does not assert ISA
semantics. It uses explicit exit 0=HALT, 1=fault; -1 unwired is rejected.
Its JSON SHA256 is
fbb0881c76b9a968a849ce46f068856a7b2ffb5681ec881fb849e2d180127333.

The full 165,760-site CPU graph, 497,280 wire destinations, 331,520
leaf inputs, and 128 launch entries was verified by an independent
executable JS hierarchy construction and exact all-wire comparison.
The complete compact JSON (generated, not committed) also passed the
Lean executable checker `CheckFullImport.lean` in 2.4 seconds including
Lean startup. Its SHA256 is
cafdebbdcff6703ab7bb0348249ff753e844bc5fa7c1621cf5218c95fa7ab545.
The exact Int32 little-endian full wire-array SHA256 is
994099182f7fc017caf75b7b506115105b2be12106cde04b3538fc79a7ea343f.
This full check is executable validation, **not** a specialized kernel
reduction of the 165,760-site certificate. The general soundness theorem
is kernel checked; a concrete small artifact also has a specialized
theorem. The direct Lean list/resolver representation is not claimed
to be efficient at the full game's scale.

## Reproduce

From the prior-art directory (with the pinned VTech lab available):
```sh
node gate0-import-check.mjs /path/to/VTech/research/vtech/lab /tmp/gate0-import
cmp certificates/gate0-cpu136.json /tmp/gate0-import/gate0-cpu136.json
sha256sum /tmp/gate0-import/gate0-full-compact.json
lake env lean -DwarningAsError=true --run CheckFullImport.lean /tmp/gate0-import/gate0-full-compact.json
lake build
```
The typed core, examples, importer and fixture were directly compiled with
Lean 4.24.0 and warningAsError true; audits returned only propext,
Classical.choice, Quot.sound (some theorems require no axioms). The root
integration must run a full Lake build on the final combined checkout.

The nested feedback fixture includes the same leaf visited twice after
leaving and re-entering its scope; the malformed receipt that skips the
right-hand pair fails. The two-bit ripple tests cover all four starting
states and a deleted carry wire. The external table tests reject an invalid
inlet index, port, exit, wrong wire count and wrong component.
The full JavaScript test rejects negative unconnected/fault codes outside
the declared mapping and dangling inlets.

This closes only the typed wiring/import proof and graph validation
portion. The asynchronous one-barrel adapter, live browser Zoom,
end-to-end source/ISA proof and physical stock realization are separate.

## Literal actual first gameplay instruction

Generate the compact graph and the actual first ISA receipt using the
current compiler/CPU in the pinned VTech lab:

```sh
node gate0-game-receipt.mjs /path/to/VTech/research/vtech/lab /tmp/gate0-import/gate0-game-receipt.json
(ulimit -s 262144; lake env lean -DwarningAsError=true --run CheckFullImport.lean /tmp/gate0-import/gate0-full-compact.json /tmp/gate0-import/gate0-game-receipt.json)
```

The native compiled ROM hash is 7a8c8ff33eb7aa49c1839e2feedf7cce99a3ba9413ed8b6ff2fbd953be2ab5ef.
The actual first instruction receipt is 168 ideal switch crossings,
start cursor 2547 (PC0) → cursor 5099 (PC1). Its initial and final states
each include all 165,760 retained bits. The receipt JSON SHA256 is
f1601704f02280516e6b8b517d2b79cbf3b89b8beaa5c9f00b5411c9c63553c6.
The Lean executable checker accepts the first positive PC/HALT boundary,
not an arbitrary terminal and not fault. The checker invokes the actual
`nextBoundaryReplay` and checks exact complete final state.
No projected macro answer is used to advance a marble.

`FullImportCheck.check_sound` and `import_certificate` prove the
executable graph check implies a constructive exact flattening.
`replayCheck_sound` proves a successful concrete external receipt check
implies that exact hierarchy and its actual first-positive traversal.
`replayCheck_native` proves for every admissible native schedule and
every initially matching native configuration the real one-barrel
network run reaches a matching final configuration and satisfies exact
aggregate contact-debt conservation. It retains native helper stages;
there is no reinitialization between local calls.

Full-table and full-receipt acceptance are Lean executable validation;
the soundness implications are kernel-checked, while the compact huge
instance is not embedded as a giant kernel `by decide` term. The
smaller exact table has a dedicated kernel-checkable fixture. Keep
`FullImportCheck.lean` as a theorem module and `CheckFullImport.lean`
as the standalone CLI wrapper (not a library import into Integrity).

The final combined executable run took 4.014 s; three independent full
receipt mutations each exited nonzero: flip the first event's old bit,
flip final retained bit 100, or remove event index 2. Each retained the
same accepted graph and failed the instruction checker. The earlier
naive List JSON parsing/run used excessive stack; the final version parses
arrays and uses a larger ordinary process stack for exact list replay.

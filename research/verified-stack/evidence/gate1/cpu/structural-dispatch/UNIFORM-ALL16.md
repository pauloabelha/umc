# Marbly-8 uniform instruction correctness and progress

`Marbly8Uniform.instruction_honesty_progress` is the all-opcode L4→L2 theorem. Its only instance premise is `uniformCheck d l a = true`, where the artifact contains immutable wiring/port/ready certificates, never a dynamic trace, expected result or a proof supplied by the user. The source premise `Legal rom s pc` quantifies over all 16-word ROM images, arbitrary legal bytes in the four registers and 16 RAM words, valid address/PC and non-faulted source. The physical retained encoding is the canonical ready image. This is not a claim about every arbitrary 37,568-bit vector: replicated bits and initialized marker states must agree. `instruction_initial_matches` proves physical validity from the canonical initializer; `instruction_native` also permits arbitrary matching native residual helper stages. `instruction_legal_end` proves source domain preservation up to explicit HALT/capacity outcomes.

The dispatcher selects one of the six earlier operations, eight MOV/LDI instructions, or one of the two RAM operations by actual ROM opcode. For LOAD/STORE, `RAMControlPath.stages_segment` is a recursive composition of four real ROM reads and four complete caller-returned address setters. `addressFold_correct` proves the four resulting digit updates exactly equal the selected low four argument bits, for every initial legal address. No host address assignment occurs. A complete literal LOAD/STORE follows; PC15 ordinary fallthrough is capacity *after* data effects. `RAMControlPath.ram_honesty_progress` consumes the existing canonical LOAD/STORE/SET proofs; the external instruction first positive boundary forbids premature PC/HALT/fault and permits same-PC jumps.

`instruction_native` invokes the Gate0 native refinement once. It constructs the chronological S/L receipt rather than accepting it, obtains the actual one-barrel run for every admissible schedule, preserves the full target retained state and matching helper residues, and proves exact raw contact plus endpoint debt balance. The result is conditional on the ideal one-barrel VTech-Net automaton contract, not measured stock-kit geometry or a physical speed claim.

## Artifact regeneration and validation

Use the canonical frozen CPU fixture generator to generate `circuit.json`, `layout.json`, and `ram-projection.json`. Use the structural-wave caller metadata exporter to regenerate `callers.json` without altering hardware wiring. Generate fetch/jump, DECD, arithmetic, MOV/LDI metadata by their own existing static exporters. `combine-artifacts.mjs` produces the six artifact; `combine-fourteen.mjs` adds group/plans; `export-ram-paths.mjs` selects all 512 actual PC×op×nibble rows from graph wires. `combine-uniform.mjs` bundles the static artifact. No handwritten instruction outcomes are imported.

```
node export-ram-paths.mjs circuit.json layout.json callers.json fetch-paths.json ram-paths.json
node combine-uniform.mjs fourteen-artifact.json ram-projection.json callers.json ram-paths.json uniform-artifact.json
./check-uniform.sh circuit.json layout.json uniform-artifact.json check-results
```

The seven exact factors are proved equivalent to the full checker by `uniform_factors`, so the driver evaluates each once against the same SHA256-pinned bytes and checks inputs again afterward. `CheckRAMControlPath.lean` is a diagnostic sub-check only. Large generated JSON and dynamic receipt data need not be committed.

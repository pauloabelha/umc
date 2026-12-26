# Marbly-8 proof index

The actual circuit is fixed: 37,568 S/L switch sites, 112,704 wire
destinations, physical PC entry, four retained eight-bit registers, a
16-word RAM and a retained 16-word instruction table. The material
model is the conditional asynchronous one-barrel network, not a
qualification of stock toy mechanics.

Each listed theorem lives in `prior-art/`. The source model is
independent of the circuit evaluator; static route certificates contain
positions, local wiring and ownership, not runtime output or traces.

| Layer / purpose | Module | Principal theorem |
|---|---|---|
| L4 ISA legal input and fault policy | Marbly8ISALegal | step_legal, store_capacity, load_capacity |
| L4 canonical loader | Marbly8Canonical | canonical_plan, canonical_register_bit, canonical_patch |
| L4 representable ready encoding | Marbly8RepresentationReady | canonical_valid_state, canonical_native_from_rest |
| L4 observation | Marbly8CanonicalObserve | canonical_rom_word, canonical_reg_observe, canonical_mem_observe, observe_pc, observe_halt, observe_fault |
| L3 bounded, contained traversal | QuietSegment, FrameAt | cut_segment, seg_append, seg_first |
| L3 register caller restoration | CPUCanonicalGroup, CPUStateFrame | canonical_read, canonical_write, two_slice_frame |
| L3 generic ordered byte fold | CPUMoveBody | bit_segment, prefix_segment, body_segment |
| L3 static cache | CPUMoveStaticCache | fastBody_sound |
| L3 arithmetic | CPUArith, CPUArithSuccessor | arith_body_meter, exact_arithmetic_instruction |
| L3 decrement | DecdBody, DecdStage | ripple_meter, stage_local |
| L3 RAM region embedding | RegionEmbedding, CheckedRegion | meter_lift, run_visits |
| L3 shared RAM word transfer | LoadWordBody, StoreWordBody | load_word, store_word |
| L3 address replicas | AddressBody | set_address_cpu |
| L3 outer caller restoration | CommandBody, CommandStatic | wrap_body, wrap_spec_visits, sound |
| L3 RAM canonical bridge | Marbly8CanonicalRAM, Marbly8CanonicalRAMPost | canonical_ramReady, canonical_load_post, canonical_store_post, canonical_address_post |
| L3 full RAM commands | CanonicalRAMCommand, Marbly8CanonicalSTORE | load_command, set_command, store_command |
| L3 no premature architectural boundary | RAMQuiet | segment_of_visits |
| L4 actual opcode fetch | Marbly8Fetch, Marbly8JMP, Marbly8JNZ | fetch_uniform, jump_uniform, branch_uniform |
| L4 canonical instructions | Marbly8UniformBase, CPUArithUniform, DecdHonestyProgress, Marbly8MoveUniform | halt_honesty_progress, jump_honesty_progress, branch_honesty_progress, arith_honesty_progress, decd_honesty_progress, move_honesty_progress |
| L4 static integrated dispatcher | Marbly8Fourteen | fourteen_opcode_honesty_progress |
| L4 actual address control | RAMControlPath | stage_reader, stages_segment, addressFold_correct |
| L1 single generic native lift | Marbly8UniformBase, Dispatcher | native_of_honesty_progress, dispatch_native |

The standard checkpoint is `HonestyProgress`: the **first positive**
CPU boundary of the actual flattened graph, exact canonical ISA
successor and a literal S/L meter. A self-jump is still a positive
traversal. A capacity fault is not successful HALT; an instruction at
PC15 may update its data before reaching the fault exit.

For VTech-Net, `FullMatches` includes the native retained state and
pending helper phases. The native theorem composes without resetting
that state and preserves the raw-contact/debt equation. Static
artifact validation and the physical model remain separate from
mechanical qualification and runtime benchmarking.

## Uniform theorem interface

| Goal | Exact theorem |
|---|---|
| L4 RAM instruction | `MarbleCore.RAMControlPath.ram_honesty_progress` |
| L4 complete CPU | `MarbleCore.Marbly8Uniform.instruction_honesty_progress` |
| L4 valid logical endpoint | `MarbleCore.Marbly8Uniform.instruction_legal_end` |
| L1 valid initial encoding | `MarbleCore.Marbly8Uniform.instruction_initial_matches` |
| L1 arbitrary matching helper schedules | `MarbleCore.Marbly8Uniform.instruction_native` |
| Static checker composition | `MarbleCore.Marbly8Uniform.uniform_factors` |

The static artifacts are assembled from the exact fixed graph and
checked independently: see
[the seven-factor contract](evidence/gate1/cpu/structural-dispatch/UNIFORM-ALL16.md).
The combined artifact is generated rather than checked into Git.

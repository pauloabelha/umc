# Instance-addressed native traversal receipts

**Question.** Can the child-level trace of a composite shared-switch component be checked without trusting the native executor's scheduler, state updates, route labels or choice of next component?

**Acceptance set, fixed before testing.** Bit flip (both data inputs, preserved frame) and NOT (both inputs) from the adjacent compiler chain in the parent course. Replay each with the five existing native schedule configurations. A separate read-only checker must accept every contact and verify every instruction boundary, fail altered identity, state, local route, missing contact, and first-exit mutations. The model is conditional VTech-Net, not an assembled or physically qualified toy.

## Layers

- L5/L4: unchanged MarbleC and Marbly; these two exercises are from the course's bit ISA, **not** the 16-opcode Marbly-8 CPU.
- L2: unchanged switch array, wire array, and actual ideal replay. The checker independently derives the successor from the current control exit and fixed wire array, stores the bit change, and checks contact/debt accounting.
- L1: checker independently verifies the local device transitions, prior state, explicit chain of local transport connections, native owner ID, first public exit and every projected checkpoint. It permits the stated admissible event choices (barrel priority, enabled visitor, idle helper only between calls), not arbitrary physical schedules. It does not call the native tick implementation. For each contact it checks the reported path against independent traversal of the template's port graph, advancing only through declared merge nodes. Two marbles released by a barrel are one contact and one shared local route record. Transport segment counts here are contact-associated route records, not individual marble movement or lift cycles.
- L0: no geometry, support, stock fit, gravity clearance or physical trial claim. Global wires are checked at the ideal boundary; this does not qualify their spatial routing. Local merge and transport contracts are logical, not established stock parts.

## Component identity proof

The seven active devices have stable IDs: B, X, C, H, D, S0, S1. Each native contact has owner switch index s and local device index d in [0,7). The dense ID is 7s+d. The following Lean 4.24.0 declarations in `ComponentOwnership.lean` are kernel checked (standard axioms propext and Quot.sound, zero sorry or custom axioms):

- `owner_leaf`, `local_leaf`: recover the owning switch and its child from the dense ID.
- `expand_decode`: round trip from dense ID.
- `leaf_injective`: equal dense IDs imply both identical owner and identical local device.
- `leaf_bound`: a legal owner and local child lie within the exact 7*n range.
- `child_frame`: children in different switch instances cannot alias.

This is a proof of the index algebra, **not** a Lean soundness theorem for the JS checker, the complete compiler, or the native scheduler. Existing checked first-exit refinement and frame theorems remain separate. Passive merge sites and route IDs are separate namespaces; they are not seven additional device slots.

## Reproduce

From this directory, with the exact engine and lessons in the parent course:
```sh
node test-component-receipt.mjs
lean -DwarningAsError=true ComponentOwnership.lean
```

20/20 native schedule executions (4 input cases), 3,030 completed ideal crossings, 20,526 native contacts, 33,065 local transport segment records; 684 pending contacts, 21,210 total charged. All independent instruction boundary arrays match exactly. Nine concrete corruptions rejected, including a correctly formed helper contact placed after the first public exit but before collection. JSON contains per-schedule deterministic digest, device counts and exact totals.

Next: independently validate active route entry/exit and global transport chains on the same bit/NOT circuits, and then integrate a compact certificate into Lean if the proof remains modular. No stock claim and no new architecture gate.

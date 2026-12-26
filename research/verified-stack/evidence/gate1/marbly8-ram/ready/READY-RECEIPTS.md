# Shared RAM arbitrary-ready certificate extension

The fixed graph still undergoes all structural checks in SharedRAM8Check.
This extension permits arbitrary supplied actual retained READY states:
extract address from actual address-replica positions, 16 words from
actual RAM and B from its real shared cells; require the entire retained
array equal reconstruction including all address copies, all ready
flags and the caller-marker frame. Compute logical LOAD/STORE frame
from those actual values, compare the complete expected retained array,
and verify the positive literal traversal. ready_sound and ready_native
are kernel checked under standard Lean axioms. Concrete receipt acceptance
is executable, not a kernel reduction of large data constants. Their
soundness is for every accepted READY state; no universal existence or
termination theorem for shared callers.

Six receipts were generated from different states reached by actual
successive CPU writes/explicit address SET/STORE/LOAD operations, no
host state updates. Addresses 0,7,15, STORE costs 862,872,882 and LOAD
costs 752 each; deliberately corrupted address replica is rejected by
the READY/frame specification before traversal. Same actual graph as
frozen Marbly8 RAM fixture. Preserve separate from future CPU graph.

Reproduce using pinned Lean 4.24 with frozen RAM8 modules on LEAN_PATH:
    lean -DwarningAsError=true -o SharedRAM8Ready.olean SharedRAM8Ready.lean
    node emit-ready.mjs /path/sl-network.mjs /path/register-cell.json ../gate1-marbly8-ram/marbly8-ram.json . .
    lean -DwarningAsError=true --run CheckSharedRAM8Ready.lean ../gate1-marbly8-ram/shared-ram8.json ready-load-7.json
    lean -DwarningAsError=true --run CheckSharedRAM8Ready.lean ../gate1-marbly8-ram/shared-ram8.json ready-bad.json

The reject must exit nonzero. Other valid receipts accept.

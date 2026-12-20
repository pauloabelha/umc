# Frozen before scripted verification
Use literal pinned minsky.py as enc/transition data; do not use its
run/checkpoint detector. Use four source productions (01,102,0,halt),
input 1021. Run three nonhalt source steps by independently applying
delete-two and append. Count the first exact ready checkpoint after each
prior one: head at first y of a nonempty standard re-encoding, q2, original
program unchanged, zero everywhere else. Detect boundaries by structure only;
do not use expected next word or future reachability. Record first status and
raw snapshots (sparse tape digests for all tested microsteps). Hard cap 5000.
Each obtained checkpoint must agree with independently computed successor
and begin strictly to the right. Tests for malformed ready images: residual
work A, corrupted program, interior head (supplied crafted witness), and an
entirely wrong but well-formed queue which must still be accepted structurally.
No general invariant, halt, leaf routing, physical experiment or Lean claim.

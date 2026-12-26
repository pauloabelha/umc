# Parametric SETADDR closure

Follow-up to SERIALRAMGENERAL.md, whose fixed-address proof files are
unchanged. The address-ready condition is now achievable by actual
ordinary SETADDR-bit calls, not merely an initialization assumption.

A setter at depth d (0 <= d < k, root=0, most-significant address digit)
has exactly 3w*2^d address RegisterCells in its static chain. The chain
uses the actual W0/W1 entries and completion wires. SerialAddressChain
proves unique ordinal identity, bounds, and actual successor wiring
until the real terminal. SerialAddressSet proves literal whole-chain
replay from an already AddressReady bank, all chosen-depth replicas
set to the new bit, all nonreplica bits unchanged, actual new address
bit encoding, and AddressReady for that new address. The retained
address value is updated in the specification using the standard
Nat.testBit XOR identity; the executor never computes that formula.
SerialAddressNative extends the same result to actual typed
hierarchy replay and every admissible native schedule, with full
room-state correspondence and exact contact potential.

One address-bit setter has exact switch-call cost
    3*w*2^d * (8 if old bit equals new, otherwise 18).
Its contact budget is seven times those switch calls; actual
executed contacts + final debt equals budget + initial debt.

SerialAddressCost proves all levels partition the replica count
    sum_{d=0}^{k-1} 3w*2^d = 3w(2^k-1)
and the aggregate cost of k separately completed setter invocations
lies in [8*3w(2^k-1), 18*3w(2^k-1)]. This is not an optimized address
update. The aggregate is the sum of individual actual operations, not
a separately constructed single full-address dispatch loop.
A later LOAD/STORE consumes the resulting AddressReady state;
native helper stages must continue from the actual state at the
operation boundary, not be reinitialized.

## Reproduction

Compile SerialAddressChain, SerialAddressSet, SerialAddressNative,
SerialAddressCost, SerialAddressExamples in this order after the
general word theorem (same Lean 4.24.0 imports, warningAsError).
Axioms are standard only. SerialAddressExamples checks concrete
(k,w)=(2,2) SET MSB and SET LSB on the same ready-bank image, exact
resulting address states, aggregate changed-address cost 324, and
the following selected LOAD. It directly instantiates set_address_native
for changing the root-most-significant digit: 108 switch calls and
modeled executed contacts + ending debt = 756 from prepared initial rest.
The prior exact Lean exporter and independent JS test
(serial-general-replay.mjs) already exercise repeated SET actions on the
same retained state at every tested shape (1968 total operations).

No claim of continuous geometry, mechanical stop timing, rail or lift
cost, optimality, or a complete ISA. The O(k*w) word-transfer result
does not include address setter calls, which can dominate due to
replicated address readers. An optimization should reduce that overhead
while preserving actual caller-return and non-destructive read proofs.

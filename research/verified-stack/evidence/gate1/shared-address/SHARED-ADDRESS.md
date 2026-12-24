# Address sharing experiment: cheap update versus expensive caller scan

An alternative to copying address data into every decoder context/node
is one common RegisterCell per address digit. Each caller marks its own
two physical flag pairs before passing through that common cell. Its
actual READ0 or READ1 exit selects which marker bank to scan. Each
skipped false mark is restored; the true mark is destructively cleared
and routes to a distinct blind entry that clears the twin. That exit
returns to the original caller with the observed value intact. The
address data is nondestructively read by the existing proved
RegisterCell. Setting its address bit uses the actual W0/W1 entrance;
no caller-marker bank needs updating. There is no host routing,
marker cleanup or address lookup.

SharedAddress4.lean proves exact full-state first exits for all eight
caller/bit cases and four write cases in a 4-caller, 64-site actual S/L
circuit. All marker flags restore and the one shared data cell carries
the new bit after write. Read caller i costs 36+12*i switch calls;
SET costs 8 if unchanged, 18 if changed. Native contact potential is
seven times visits plus starting/minus ending actual helper debt.
SharedAddressTradeoff.lean proves typed flattening and all native
schedules for accepted receipts. Negative control: skip setting the
second marker at caller 2; data=1 selects the empty bank and reaches
the actual fault terminal. The old read certificate fails.

The general static generator owns 16+12*m sites (one 16-site data cell,
two banks of m six-site caller markers). This is less than m
independent 16-site address data replicas when m>4; for m=4 both use
64 sites. The m=4 exact timing is theorem-backed. Larger m read/write
formula is sampled only, not universally proved.

## Fair read/update workload

For four independent data replicas, one uniform read round (one call
per caller) costs 48 switch crossings; a complete replicated update
costs 4*8 or 4*18. The shared implementation costs 216 crossings
per uniform read round and 8/18 per update. The exact m=4 inequality:

    shared wins if 168*readRounds < 54*changedUpdates
    or, for unchanged writes only, 168*readRounds < 24*unchangedUpdates.

Equivalently the changed-update/read ratio must exceed 42/54 ~=0.778;
unchanged-update/read ratio must exceed 42/24=1.75. Mixed workloads
sum the respective saved cost; all numbers are modeled switch visits,
not geometric travel. Cheap SET comes at substantial read overhead.
Do not replace the baseline decoder automatically: this design is an
independent candidate with a measured tradeoff. In a large decoder,
linear scans can negate the prior O(kw) transfer bound, and no
O(k+w) or general scalable addressing improvement is proved.

## Reproduction

Lean 4.24.0: compile SharedAddress4.lean and
SharedAddressTradeoff.lean, warningAsError. Both audit only standard
axioms. Then:

    lean --run ExportSharedAddress4.lean > shared-address-export.json
    node shared-address-replay.mjs path/to/sl-network.mjs shared-address-export.json

The executable test constructs marker banks independently through
the existing Builder.reader, checks all 192 wires, six declared
operation inlets and both retained-state presets exactly against the
actual flattened Lean output; exercises 76 operations in m={1,2,4,8}
including real sequential SET/READ on the same retained state and
a missing-twin fault. No geometry, stock qualification or full ISA
integration is asserted.

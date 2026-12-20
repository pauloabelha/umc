# Two callers, two addresses: ideal read → common continuation → write-back

This is a fixed read-and-invert command, not a programmable processor.
Each caller/address has one entry. A local two-site pair plus one duplicator
sets its physically separate tag, then selects the requested memory
location's caller-specific read port. All old-data outputs converge at one
common return *after* restoring the selected memory. They can merge here
because this command always inverts, independent of the old value.
The test does not claim the old value remains available after the merge.

The common return probes the four tags in order. An unset tag transiently
flips and is restored on its skip path. A set tag flips back to unset
and dispatches to an address-and-caller-specific flip port. From that
point until completion the current track carries both identities, not
another software variable. Each memory bit has physically synchronized
copies shared by the two callers. Its two write ports finish on their
respective caller's track.

72 literal sites (16 tags, 28 per memory bit); 216 output wires, counting
internal primitive wiring; 76–100 transits per request. All 32 requests
over the four starting words and the fixed eight-request schedule pass,
with repeated callers and consecutive same addresses. At common return
the old memory is intact and only the selected tag differs from boundary
state. At completion every literal state bit is checked against the new
coherent word and reset tags. Removing the selected scan-to-write edge
produces the expected missing-edge failure. This is not a claim of
transactional rollback, minimality or comparative superiority; it
isolates a capability absent from the previous single-command
shared-head probe. It has no physical track layout, lift or clearance
budget, and no inference about 1,666-site cell replacement.

Replay from this directory:
```sh
sha256sum -c frozen.sha256
PYTHONDONTWRITEBYTECODE=1 python3 probe.py | cmp - receipts.json
```

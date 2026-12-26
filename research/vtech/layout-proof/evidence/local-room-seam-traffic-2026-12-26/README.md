# One powered seam: count marbles, not highlighted links

[Previous result](../local-room-single-seam-2026-12-26/README.md): there are
exactly two possible single powered links in the integer-height relaxation,
8 (before the barrel) and 12 (after the barrel).

## New result

A paired release moves **two** distinct marbles over link 12. The existing
`nativeEventPath` intentionally returns the set of highlighted links,
not a multiset of token transports. Counting its entries as elevator
trips would undercount both releases. Do not change the renderer's
highlight contract; use a separate role-preserving traversal receipt
for throughput/energy estimates.

The new observer follows each role through the actual source-derived
netlist chain, including external inlet traversal. It checks the barrel
occupancy equation on every event:

    occupancy_before + arrivals = occupancy_after + departures

If a boundary has an outstanding helper return, p = 1, otherwise p = 0.
For a call with b = 1 for Blind, 0 for Branch, and final pending indicator q:

    after-seam departures = 4 b
    before-seam arrivals + q = 4 b + p.

Thus at settled boundaries the workload is identical at either seam:
four marble traversals per Blind call and zero per Branch call. Across
first-exit boundaries before-seam traffic may be deferred; do not erase
the pending return or charge it twice. The equation composes by addition
and cancellation of boundary terms. The three kernel-checked conservation
lemmas are separate from the finite executable source audit.

| Call | Link 8 marble traversals | Link 12 marble traversals |
|---|---:|---:|
| Branch | 0 or 1 | 0 |
| Blind | 3, 4, or 5 | 4 |

The independent observer exhausts all locally enabled distinct event
paths (both priorities with identical events deduplicated) from all 12
admissible boundary inputs. 560 terminal paths (20 Branch, 540 Blind),
1,732 event-prefix balance checks; all 540 Blind paths expose the factor
of two if visual highlights are used as a token counter. Actual retained
bit, exit and contact/debt identities are checked as well.
This is discrete model accounting, neither measured timing nor physical
lift reliability. A two-token release is one logical event, not a
guarantee of two concurrent or two consecutive physical lift pockets.

## Consequence for the stock design

The pre-barrel seam remains a promising design because it does not
place a lift between discharge and sorting. It does **not** reduce the
settled number of token ascents relative to a post-barrel seam. A real
part must handle both materials, arrival envelopes, queuing, capacity,
and automatic reset; no certified stock placement or measured energy
number follows. The manufacturer Free Fall Vertical Set guide's T-16
and T-17 assembly illustrations remain a candidate receiving assembly,
not proof of simultaneous dual-inlet capture. No unverified connector
or stock designation was added.

Reproduce from this directory:

    node verify.mjs | cmp - summary.json
    lean -DwarningAsError=true SeamTraffic.lean
    sha256sum -c SHA256SUMS

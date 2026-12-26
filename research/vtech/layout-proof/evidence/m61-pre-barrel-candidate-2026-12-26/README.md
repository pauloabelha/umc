# Stock candidate M-61: final merge and pre-barrel ascent

Status: manufacturer-documented cross-kit candidate; **not** a validated
mechanical component or a stock room assembly.

## Source evidence

VTech's [80-571600 construction guide](https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf),
printed p. 01, identifies one M-61 bucket-lift tower in the T-Rex Dino
Thrill Track kit. Printed p. 02 (left panel) illustrates standard and
metal-core marbles entering the common tray from opposite rails, both
types on the bucket mechanism, and one upper continuation. Printed
p. 16 step 3-6 shows a supported installation, using two B-01, one
T-06, one T-07, one T-02, M-61 and its decorative M-63 sign, over
the supports and base built in earlier steps. This is not a complete
bill of materials for an independent two-feed circuit.
The [UK product page](https://www.vtech.co.uk/product/detail/21179/Marble_Rush_Magnetic_Dino_Adventure)
distinguishes the motorized rotating lift from the metal-specific
spiral. Do not substitute M-60, which the same guide depicts being
actuated by hand, for an autonomous mixed-material lift.

Printed p. 02 also depicts the M-56 magnetic zipline with the metal-core
marble continuing and the standard marble falling. This is manufacturer
evidence of the intended material-specific split, not a measured
capture/exit envelope or automatic reuse contract.

## Binding to the actual room

The source-pinned elaborator has links 6 = merge2.out -> merge3.left,
7 = S1.helper -> merge3.right, 8 = merge3.out -> B.in. One M-61 is a
candidate to implement merge3 and link 8 jointly; the other four
merges remain open. Paired discharge stays directly downstream of the
barrel towards X. The earlier single-seam result is a height-only
relaxation; the actual M-61 rise, slopes and port locations must be
measured, not assigned the abstract minimum height.

## Source-derived test obligations

The executable audit projects the actual finite room transition paths
onto merge3 feed arrivals, including the external arrival. LC means
control role entering the left feed, LH helper role entering left, RH
helper entering right. Roles are not assumed to be specific materials.
All 560 terminal paths and 1,732 contact prefixes from 12 boundary
states are covered, with the original exit, bit and debt checked.
The first-exit words range from empty to five ascents and have eight
distinct within-call adjacent pairs. There is no RC at this logical
interface; this is not a permission to ignore capture on the physical
right feed.

The left feed is shared: 505 paths include LH and 495 include both
LC and LH. Thus pairing a dedicated material with each feed (left
control only, right helper only) would exclude legal executions.
The manual's single illustrated mixed arrangement is insufficient.
The word counts are exhaustive discrete paths, **not** probabilities,
physical arrival times, occupancy, or throughput. In particular,
LC LC is two passages of the logical control role, not necessarily
two control marbles simultaneously resident in the tray.

## Next physical test (not executed)

1. Reproduce the documented stock support and receiving arrangement,
   with two independently observable feeds and a single catch.
2. Test each supplied material at each feed individually, then
   same-feed mixed pairs in both orders and inter-feed mixed pairs
   in both orders. Include the eight source-derived adjacent
   pairs, repeat at different pickup phases/load and relative
   arrival gaps; retain all failures. Full test sequences must
   preserve actual token identity/re-entry, not invent extra marbles.
3. Record time of inlet arrival, pickup and upper departure, each
   identity, jams/escapes/backflow, any reorder and time of readiness.
   Establish nonempty input/exit position, speed and spin envelopes,
   including battery/tolerance variation, before connecting M-18.
4. Verify the paired barrel is the rendezvous, not the lift. Check
   both materials, capture, exit envelopes at the next inlet,
   and the helper debt condition without a reset or intervention.

No geometry, renderer, stock status, timing or physical reliability
claim changes. The rocker remains unqualified. No trial has been run
on a real M-61.

    node verify.mjs | cmp - summary.json
    sha256sum -c SHA256SUMS

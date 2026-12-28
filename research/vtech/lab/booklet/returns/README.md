# Powered approaches to the shared barrel

The [upper stack](stack.mjs) mounts three instances of the same
[M-03 and two T-08 approaches](../merge/installer.mjs) above
[merge3](../m18/feed.mjs). Gravity carries arrivals from merge0 or
merge1 through merge2 to merge3. The neck is a downward aperture
with a 23 mm radial tolerance. Its position is a placement parameter.
An inlet names the incoming physical branch. No inlet label survives
inside a marble. In the shared room the C and H phase rockers carry
the state after the initial merge.

## Stack screen

Test a stationary drop at 140 mm from each upper neck on each side.
The two arms of merge0 carry control marbles. Both arms of merge1 carry
normal marbles. The horizontal spacing grid is 110, 120 and 130 mm
within the 155 mm receiver approach. The vertical spacings are 125,
135 and 145 mm to clear the 100 mm high arms. Reuse the barrel
experiment's three final neck offsets of −20, −12 and −4 mm.
Check one retained marble with the original hinge bounds after
3,200 ticks. Record the first merge3 crossing and terminal position in
40 mm cells. The [screen](stack.jsonl) yielded 62/108 retained drops.
All four arms passed at all three heights for 130 mm spacing and −4 mm
offset. The 135 mm height was used for the return trial. This screen
does not exercise arrivals moving at lift discharge speed.

## One control return

[This limited experiment](test-control.mjs) starts B at merge3.right
and C 1.5 seconds later at merge3.left. It ends the B path at H.data.
The original C travels through the actual tray, receiver, magnetic
splitter, C rocker and its left outlet. The [route](lift.mjs) uses
thirteen copies of [Loop's pocket wheel](../../../../../src/components/ferry.js)
and twelve [beveled seams](../loop/assembly.mjs) with a continuous
eight-second motor period. Each wheel raises its ports 60 mm. Seams
cost some height. A pair of level 80 mm quarter turns, a straight,
a descending ramp and a final turn carry C back to merge0.right.
The last turn is registered against the outside wall of a 35 mm
approach, offset 12.5 mm from the center of a 60 mm track. Dimensions,
clearances and mating surfaces need measurement.

The [record](control.jsonl) uses metres and 960 ticks per second.
Count each forward wheel exit within 35 mm laterally and −5 to +36 mm
vertically of the discharge. Check the three downward neck crossings
and observe C still in the settled tray 1,440 ticks later. At a
160 mm final radius C returned and passed this check at tick 63,088.
At 155 and 170 mm C escaped after merge2. Removing the first lift
caused escape before the first wheel crossing. This is a sensitive
pilot with no H or S return installed and no approach before the
first C wheel. It fails the robustness gate. See the [shared
experiment](../shared-physics/PROTOCOL.md) for the coupled room.

From this directory, with Node 24 and locked dependencies, run

```sh
node test-stack.mjs | cmp - stack.jsonl
node test-control.mjs | cmp - control.jsonl
```

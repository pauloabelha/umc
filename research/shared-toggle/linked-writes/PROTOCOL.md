Freeze: start with n=0 and m=0 or 1. Program Q writes 0 and moves right;
read parity 0 routes to X, writing 1; parity 1 routes to Y, writing 0.
At Q re-entry require X:A X:a X:B X:b after 6 or Y:A Y:a Y:B Y:b
after 7. X then re-enters terminal namespace E00 with three a symbols
after 8 additional deletions; Y re-enters E10 with one a after 6.
Right counter is zero throughout re-entry. Control swaps continuation
names in Q's encoded productions only. The same source inputs must
switch second instruction/left counter and re-entry namespace (E10
for m=0, E00 for m=1). Check all structural ready checkpoints against
source recurrence, without steering. Stop at observed second re-entry,
not machine halt. Cap at 30 million table steps per trial, test original
both cases and swapped m=0 on pinned table; preserve any cap.

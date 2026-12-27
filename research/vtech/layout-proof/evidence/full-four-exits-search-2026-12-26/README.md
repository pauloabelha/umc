# Full four-exit two-bit shared counter: bounded synthesis attempt

The six-switch Fixed-Wiring course register has four distinct terminal
labels: Incremented, Overflow, Decremented and Zero. This is stronger
than the four-switch guarded register whose INC wraps silently and whose
successful INC/DEC share a Normal exit.

Target: on logical 0..3, INC wraps modulo 4 and reports Overflow exactly
at old 3; DECJZ leaves old 0 unchanged and reports Zero, otherwise
decrements and reports Decremented. Ordinary INC reports Incremented.
All requests use one fixed netlist, arbitrary feedback allowed.
One distinct boundary pose per logical value is imposed by this positive
witness search, not by the original model.

The deterministic randomized-order partial-wire search checks complete
request traversals, rejects repeats of the full (cursor, pose vector)
configuration, and rejects conflicting boundary encodings or terminal
labels. Fix the zero encoding to all zero by independent bit
complementation, and INC to the first site by renaming sites. Try both
INC ports and all different DECJZ ports. Each inlet pair receives a hard
cap of 100,000,000 recursive trace-node attempts.

* N=4: 14 inlet pairs; all reached the cap, no witness.
* N=5: 18 inlet pairs; all reached the cap, no witness.

This is **not a lower-bound proof**: it neither exhausts partial wiring
trees nor covers relational encodings. It provides no evidence of
nonexistence beyond the explored prefix. The six-switch explicit upper
bound remains the smallest full-interface circuit established in this
project. The previously checked N<=3 lower bound for the weaker guarded
interface applies by merging the three nonzero terminal labels (including
Overflow) to Normal. Thus 4 <= full-interface minimum <= 6 in the
specific ideal fixed-wire shared-switch model; the lower bound is
computational, not kernel-certified. No stock geometry or physical trial.

Reproduce with C++17:
```sh
c++ -O3 -std=c++17 search.cpp -o /tmp/search4
c++ -O3 -std=c++17 -DNSITES=5 search.cpp -o /tmp/search5
/tmp/search4 > four.txt 2> four.log # return 1: no witness within budget
/tmp/search5 > five.txt 2> five.log
```

Next, consider a constraint solver or constructive synthesis from
specific paired-counter structures. Do not simply increase this search
budget or treat this negative screen as a theorem.

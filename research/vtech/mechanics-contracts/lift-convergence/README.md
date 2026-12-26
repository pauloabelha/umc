# Lift-convergence audit: phase, capture and time must be separated

This follows the frozen 240/480 Hz phase sweep with 16 fresh all-phase
samples at 960/1920 Hz and four explicitly adaptive diagnostics at
3840/7680 Hz. The same 30 pinned source files and original Rapier 0.20.0
backend remain unchanged. Archive every result; none is replaced by a
later successful run.

| Frequency | Outcome | Scope |
| ---: | ---: | --- |
| 240 Hz | 7/8 exited | earlier all-phase sweep |
| 480 Hz | 8/8 exited | earlier all-phase sweep |
| 960 Hz | 8/8 exited | fresh all-phase sweep |
| 1920 Hz | 7/8 exited | fresh all-phase sweep |
| 3840 Hz | 2/2 exited | selected phases 1 and 4 |
| 7680 Hz | 2/2 exited | selected phases 1 and 4 |

The phase-0 240 Hz escape is not the only problem. Phase 1 (empty-wheel
wait 1.125 s) also escapes at 1920 Hz after 2.496875 s; it never rises above
the initial 12 mm height. At the finer two levels it exits, but its exit
times are 6.08177 and 5.07513 s. Phase 4 (wait 4.5 s) changes by 2.00208 s
between 960 and 1920 Hz and by 2.00833 s between 3840 and 7680 Hz. Thus the
finer steps have not established a reliable success or 100 ms timing
contract. Of 36 total model runs, 34 exited and two escaped. These are
fixed tests, not independent draws or a hardware reliability estimate.

## New exploratory observation: a pocket clock

Successful exit time contains two very different quantities. The
unchanged source rotor has period 8 s and eight evenly spaced pockets;
the pocket-alignment period is therefore 1 s. Write the absolute
simulation exit time as

    t_exit = n * 1 s + r, where 0 <= r < 1 s.

Across all 34 successful exits (including the older sweep), the observed
residual r lies in [0.1901041667, 0.2125] s, a width of 22.3958333 ms.
Large multi-second differences are mostly differences in integer pocket
indices, not in where the wheel is within a pocket period when the ball
finally exits. This is an exploratory, post-hoc decomposition using exact
tick fractions. It is not a bound on future exits or evidence that a
particular pocket physically captures the marble. Geometry and contact
receipts must explain the index; successful exit phase alone cannot show
capture or progress.

A useful next mechanical contract could distinguish (1) verified entry
capture or a bounded number of unsuccessful pocket opportunities, (2)
traversal/discharge in an admitted exit window, and (3) ready-for-next
handoff and drive capacity. A correct discharger with unbounded waiting
or possible escape is not a correct lift. Do not insert a virtual timer to
force progress. A physical guide or rejection/catch path must be earned
and sourced, not invented in the topology.

Observed success potential differences: 2.886–2.901 mJ; translational
kinetic energy differences 0.367–0.378 mJ. These are not motor work. No
new Lean theorem, stock qualification, measured energy, readiness or
validated numerical integrator. Both failures are counterexamples to
unconditional transport for these simulations, not measured stock
failures.

## Reproduction

From this directory:

    python ../lift-phase/pin_sources.py /path/to/umc > /tmp/ferry-source-pin.json
    cmp source-pin.json /tmp/ferry-source-pin.json
    node sweep.mjs /path/to/umc > /tmp/ferry-fine.json
    node followup.mjs /path/to/umc > /tmp/ferry-diagnostic.json
    python verify.py > /tmp/ferry-summary.json
    cmp summary.json /tmp/ferry-summary.json
    sha256sum -c SHA256SUMS

The sibling lift-phase receipt is included in the parent manifest; check
that too. The verifier checks complete groups, initial states, terminal
conditions, and energy arithmetic, then computes pairwise timing
differences and exact pocket-clock residuals. Diagnostic sampling cannot
erase earlier outcomes.

# Fixed-phase numerical sensitivity at finer time steps
Replay all eight predeclared nominal release phases from lift-phase (not just the escape or worst discrepancy), at 960 and 1920 Hz. Use the same unchanged source and Rapier 0.20.0, identical launch, observer, 20 s timeout, and empty-wheel waiting time. No parameter changes or retries. Archive sampled trajectories plus exact terminal states. Compare success/fault, exit time and terminal potential/kinetic energy across all four resolutions. Treat agreement only as sample agreement; no validated integrator or measured hardware. A finest-pair difference over 0.1 s is a practical counterexample to a 100 ms numerical timing tolerance in this sample, not a physical bound. Record all differences even if smaller than 0.1 s. Check the wheel period from source: 8 s per turn, eight pockets, one second between pocket alignments. The 1.125 s spacing advances the fractional pocket phase by 1/8; it does not mean 1/8 revolution. The old receipt's pocketPhase refers to the fractional pocket phase.

Triggered follow-up, declared after the complete 960/1920 pair was frozen:
phase 1 changes from exit to escape; phase 4 has the largest common-exit
difference. Run these two specific phases at 3840 and 7680 Hz, once each.
These four adaptive diagnostic samples are not another all-phase sweep,
and must not replace any earlier failures. Test whether the two observed
contradictions persist or move again.

# Semantic test bench

Run `npm run test:semantic` for the headless checks, or `npm test` for
the full suite including the existing collision-simulator tests. The
semantic target imports neither a renderer nor a physics engine.

| What must remain true | Test |
| --- | --- |
| Each primitive in every registered catalog assembly fulfills its declared inlet/branch/state contract. | [components](components.test.js) |
| A primitive cannot change the owner of a passage, invent an output, replace the marble or return an impossible delay. | [passage contract](passage-contract.test.js) |
| Caller and old-bit result survive arbitrary A/B order within the bounded exhaustive sweep. A cut stops the affected caller while leaving the other working. | [composition](composition.test.js) |
| Stable same-time order and priority agree with a sorted-list reference under seeded mixed queue operations. | [scheduler](scheduler.test.js) |
| Named routes, including two routes between the same ports, return precise integer cells and owner at stage boundaries and handoffs. | [cells](../cell-execution.test.js), [tracking](../marble-tracker.test.js) |
| The finite seven-instruction assembly matches an independently executed instruction table until explicit overflow. | [machine](../lattice-machine.test.js) |

The registry guard fails if a new catalog primitive name or inlet lacks
an independent entry in the contract table. The test expands that table
over the actual instances, sides, states and speeds, not just the catalog
summary. Geometry-only helpers are not semantic components: a rocker
shape is covered via its owning TGate. Research-only assemblies outside
the catalog are not implied by this inventory. The ideal two-port
toggle is added explicitly. The paired-toggle sweep covers 252 nonempty
caller words in total (both initial bits, lengths 1–6).

For a small test of the tests, run
`node scripts/check-semantic-test-strength.js`. It applies five
controlled defects to a disposable copy and requires a relevant
assertion failure for each. This is a targeted [mutation check][mutation],
not a project-wide mutation score. None of these tests upgrades a
semantic result to evidence of physical operation or universality.

[mutation]: https://research.google/pubs/state-of-mutation-testing-at-google/

The panel shows a single reused active-cell outline. It uses a declared
discrete route in semantic mode and the signed center bin in physical
mode, hiding the outline when the location is unknown or execution has
exited. The history table displays at most 80 recorded visits; the
complete trace remains available from the execution and the log download.
For the desktop and mobile browser regression, start Vite and run
`node scripts/test-mobile.js`. Use `BASE_URL` and
`CHROMIUM_BIN` if testing against a different server or Chromium binary.

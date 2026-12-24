# Can Marble Rush Compute Anything? — student companion, revision 2

24-page companion to the 16-page LIPIcs FUN research manuscript. The new two-page proof derives the six-site impossibility (restricted to three stateless material sorters and the direct-read one-barrel architecture) from actual local transitions, not enumeration. This is conditional on the ideal part laws; no unmodified stock-kit qualification or global part-count minimality is claimed. See the checked theorem at UMC revision 66661daa6eabf8099473d8dd692ecdb69abed946, research/shared-toggle/one-barrel/PhaseRoutes.lean and PhaseRace.lean.

Build with `./build.sh` using LaTeX and TikZ; the shared vector diagram phase-race.pdf is reproduced by the conference edition's figures.py. The environment-specific build was also exercised using build-cloud.sh. All 24 pages were rendered and reviewed. The first edition remains available in Git history.

## Revision 3
Adds the no-phase argument, the stronger seven-site count over stateless sorter
counts, the Factorio comparison, finite-size Turing Tumble and the conservative
join connection. See the conference edition's REVIEW-R3.md for source scope.

## Revision 4
Replaces the restricted three-sorter phase-race proof with the stronger,
arbitrary-sorter path-pairing argument and explains its component-wise
minimum in two pages. Adds the precise historic Libbey comparison. All
restrictions on geometry, physics and source of unboundedness remain.

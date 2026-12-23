# Pinned upstream compatibility definitions

Repository: <https://github.com/WolframInstitute/UniversalityDB>

Revision: `edc872942c0df1b1bf2d9b0b6e4a325d1143ee13`

The files are byte-identical to the upstream revision, distributed under
the included MIT license:

| File | Upstream Git blob SHA |
|---|---|
| Lean/ComputationalMachine.lean | 7bc1da9ac4d3c73264da445d1bd1d299db63ec7f |
| Lean/SimulationEncoding.lean | 73067a3c175b9e4ddea05f0c106af9e46775057d |
| LICENSE | abd8693d9a8ffaaa23beb06a211b066a55a61f62 |

Only the two small interface modules are included so the existing project
remains independent of additional mathematics packages. They are not
modified. The native proofs and adapter belong to UMC; no endorsement
or upstream acceptance is asserted.

# When May a Marble Stop?

[Read the paper](FUN.pdf) · [Student edition](../student-label-cut-edition/STUDENT.pdf) · [Network paper](../short-call-edition/SHORT-CALLS.pdf)

The anonymous FUN manuscript treats explicit finite tables. The opening one-bit game gives the unbounded gap. The proof of the reverse reduction works even if every original call ends with the same output and the same store. The shortest counterexample has a sharp linear bound for terminating calls. Divergence permits quadratic growth. Appendix A retains the smaller ready/paused construction and works through its four-turn example. The second paper treats locally specified networks separately.

The [proof map](../label-cut/README.md) links the claims to Lean 4.24.0. The [literature notes](../label-cut/PRIOR-ART.md) distinguish the mechanisms from existing graph and automata results. The [replay guide](../protection-experiments/README.md) documents finite tests, including construction variants.

## Reproduction

Use a full TeX Live installation with the LIPIcs dependencies and Inkscape. Run `./build.sh` here. It exports the three SVGs and runs pdfLaTeX three times using the LIPIcs v2021 resources under `../fun-edition/template`. Run `sha256sum -c SHA256SUMS` on the distributed files before rebuilding. Different font installations and PDF metadata can change rebuilt bytes.

From the parent directory run `python3 verify_integrity.py` and `python3 protection-experiments/run.py`. Polynomial running time, NP-completeness and the engineering interpretation are argued in the paper. The reduction semantics, executable reset compiler, table row count and shortest-word results have Lean proofs.

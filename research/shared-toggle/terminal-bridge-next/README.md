# Actual Minsky q3 left scan

With the real fixture table (not a second handwritten table), Lean proves:
when q3 starts on the right end of n y marks with a zero immediately to
their left, it takes exactly n source moves before a real halt request.
Every y is rewritten as itself, and the **whole** tape at the halt boundary
equals its initial tape. Thus any paired output already downstream of
this scan survives it; even outside the marked window the tape is unchanged.
The checked q3/A clause leaves q3 rather than halting or extending the
same scan, so the window hypothesis is material. No inference is made
that arbitrary encoded tag computations reach such a window or that
unparsed residual headers are always yA/yAA.

Prerequisites: the checked olean files of minsky-cell-lean, fixed-neighbor
and signed-prefix. From this directory run
`bash check.sh /absolute/path/to/research/shared-toggle` on Lean 4.24.

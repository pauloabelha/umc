# Rank-certificate synthesis for the four-exit counter

A different search formulation from the earlier truncated DFS.
It searches the same *canonical four-boundary-poses* interface, not
relational encodings. Each of N sites has Branch (flips and selects
new pose), Blind (flips and selects fixed output), and three fixed
outlet wires. Any outlet can target any inlet or one of four distinct
terminals. A finite configuration comprises physical pose and current
inlet, so there are at most M = 2N*2^N internal configurations.

Encode the wire destinations and four distinct canonical poses as
bitvectors. By renaming sites and complementing poses (also swapping
branch outlet wiring), fix zero pose to zero and INC to site 0.
Both inlet types remain possible. The other entry is distinct.
For each internal configuration use three auxiliary finite functions:
rank, terminal label, terminal pose. A positive rank means that the
configuration belongs to the terminating proof region. One local
transition has precisely two possibilities:

- Terminal: its exact label and post-flip pose must match the certificate.
- Internal: the successor must have positive strictly smaller rank and
  the same certified terminal label and pose.

Require a positive rank at each of the eight canonical starting
configurations along with the correct final pose and label.
These conditions are sound: ranked progress follows by induction on
fuel (`Ranking.ranked_run`), and the zero-rank counterexample explicitly
shows why positivity is essential. Conversely, if a fixed board
satisfies all eight terminating calls, set the rank of each reached
internal configuration to its remaining visits and label/pose to its
actual outcome. Because a deterministic run cannot repeat a configuration
before terminating, every rank is <= M and fits the selected bitvector.
Set all other ranks to zero. Thus the finite encoding is complete for
this restricted interface, though this argument is not a Lean
formalization of the SMT-LIB translation or of the solver kernel.

The positive control pins the established six-switch board from p54
(renamed sites AU/AV to satisfy site-zero normalization), and returns SAT.
The independent model replay checks all eight requests using literal
flips and wires; no solver-generated rank or terminal annotation drives
execution. Four and five switch searches use fixed 90,000 ms per solver
call; unknown is not UNSAT. The two existing branches and main are
unchanged. No VTech-Net/stock physical claim.

The generic ranking proof was checked on Lean 4.24.0, warningAsError,
with only standard axioms. Reproduce using locally installed libz3
version 4.13.3.0 and Python ctypes; no package installation:
```sh
lean -DwarningAsError=true Ranking.lean
python solve.py 6 10000 pin
python verify-model.py 6 6-pin
python solve.py 4 90000
python solve.py 5 90000
```

## Actual results

- Six-switch pinned positive control: SAT in 0.673 seconds, all eight
  independent literal replays pass (2, 12, 4, 2, 2, 4, 8, 2 visits).
- Four-switch synthesis: unknown, timeout after 90.024 seconds.
- Five-switch synthesis: unknown, timeout after 90.055 seconds.

No new circuit and no stronger lower bound. The useful artifact is a
rank-based, independently validated constraint encoding, which avoids
choosing arbitrary path lengths or forcing all impossible configurations
to terminate. Do not extend the timeouts merely to fill an hourly slot.

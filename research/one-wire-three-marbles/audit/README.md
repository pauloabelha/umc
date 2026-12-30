# Referee record and replay

[Referee.pdf](Referee.pdf) is the original report on the earlier drafts. Its page references and its combined 22-check count belong to that review. [inputs.sha256](inputs.sha256) identifies the old inputs, including a separate paper on pins. It is a historical record, unsuitable for checking the revised PDFs.

| Report pages | Finding and location in this track |
|---|---|
| 3–4 | Source limits and the reduction type. See the bibliography and [open checks](../TODO_VERIFY.md). |
| 9–11 | Apply finite branching to single contacts, bound the heights of rounds separately and test fairness at the monitor. Section 10 gives the per-fork reset condition. The single-fork obstruction assumes the stated private witness architecture. |
| 12–13 | Recompute the bound inside each critical component using its actual incoming supply and exceptional rows. [phase_chain.py](phase_chain.py) exercises the unbounded family for radii 1 through 10. |
| 14–15 | Separate reset launches at every wired position are essential. [feedback.py](feedback.py) tests the threshold, translates the wiring while fixing the launch site and counts words through length 12 for two toy languages. |
| 16–19 | The proof obligations for a physical projection, a decision procedure, the compiler and ranks remain outside [Monitor.lean](../lean/Monitor.lean). The monitor has seven dependency reports here. |

## Reproduce

Use Python 3.11 or newer with assertions enabled. From the paper directory run

```sh
python3 audit/replay.py
(cd lean && python3 verify.py)
```

[Replay receipt](../logs/tests.log) · [Lean receipt](../logs/lean.log)

The first command compares seven submitted transcripts and three additional tests against their recorded output. The first submitted entry [run_checks.py](submitted/run_checks.py) runs four scripts. The submitted [spacing test](submitted/spacing.py) evaluates open responses. The additional feedback check iterates closed responses until a fixed point or the obstruction threshold proved in the paper. Reaching the iteration limit is a test failure. Several scripts reuse the same track builder or open evaluator, so an error in the model can survive replay.

[Adversaries.py](Adversaries.py) explores DECJZ for seven starting marks and checks mixed components. [Its output](adversaries.txt) counts states separately for each instance. The 384 critical profiles and 6,144 downstream variants test finite examples only. The [phase-chain output](phase_chain.txt) checks the stated upstream profile by substitution, then simulates the downstream component. Leastness of the upstream profile requires a proof.

## Provenance

- `Proof-Audit.zip` (SHA-256 `baa2c4df1b541d90a95d527f45445f0943210f0149d0ead572a1948cf352b23e`) supplied [submitted](submitted/). The pin script and its expected output are omitted. The runner drops that one invocation and updates the count. All seven numerical transcripts are unchanged.
- `Verification.zip` (SHA-256 `3d1beb4cfb1498be6c272d7633936c04c8bd5110f38febf9b2653f13cfeccbe1`) supplied the report, the historical input list, the three additional tests and their outputs, the monitor and toolchain. The outer replay runner and [summary transcript](replay.log) reflect the seven submitted entries retained here. [verify.py](../lean/verify.py) isolates the monitor and checks the exact seven report names.
- The original report has SHA-256 `88ad51195ba79e41245d5f2f814caf81b53158ca74f5c43bf7860c64a6c47839`.

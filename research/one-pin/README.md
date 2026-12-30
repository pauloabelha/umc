# One pin and its nearest neighbour

**Status** — Revised preprint pending human byline and citation sign-off. [Manuscript](One-Pin.pdf) · [standalone source](One-Pin.tex) · [citation record](TODO_VERIFY.md)

The main theorem relates explosion on arbitrary stable backgrounds to fixed-site definability. The appendix treats the empty lattice with one pin. The input is a lower bound on the number of firings. The final height may be negative at the pin.

## Formal scope

[Pin.noJointFormula](lean/Main.lean) excludes a single first-order additive formula for the graph in the four variables (n,x,y,m). The proof covers the least admissible field, the quadratic barrier, positivity at each chosen axis position for some pin, and nondefinability even for the zero section on that axis. It does not assume semilinearity. [Presburger.lean](lean/Presburger.lean) proves finiteness of residual predicates in a concrete additive language with integer quantification. [Obstacle.lean](lean/Obstacle.lean) defines and proves leastness on the infinite lattice.

Sections 1–4 are paper proofs. In particular no Lean result here establishes the explosion criterion, the logarithmic constant at a fixed neighbour, or harmonic measure. There is no priority claim.

## Rebuild

Use Lean 4.24.0 on PATH or elan, Python 3.11 or later with assertions enabled, and Tectonic with Latin Modern. Run from this directory.

```sh
./build.sh
(cd lean && python3 verify.py)
python3 pins.py
```

Pass `--only-cached` to the build script for an installed Tectonic bundle. The manuscript also accepts standard LaTeX with the listed packages. The verifier uses an empty temporary build directory, trust level zero, warnings as errors, and checks every reported dependency against propext, Classical.choice and Quot.sound. Both intentionally corrupted variants must fail. [Lean log](logs/lean.log) · [TeX log](logs/latex.log) · [finite checks](logs/pins.log)

The [original archive replay](logs/verification-archive.log) records all 22 checks in the supplied Verification.zip (SHA-256 `3d1beb4cfb1498be6c272d7633936c04c8bd5110f38febf9b2653f13cfeccbe1`). Fifteen concern this paper and seven concern a separate monitor. For an independent build here [Checks.lean](lean/Checks.lean) keeps the fifteen and adds seven pin-specific dependencies. The two totals overlap. The original monitor is unnecessary for this proof.

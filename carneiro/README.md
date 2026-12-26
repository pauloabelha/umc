# Carneiro → UMC

An independent connection to Mario Carneiro's computability formalization in
Lean Mathlib. This optional adapter imports Mathlib; **the original FUN proof
does not import this adapter or Mathlib**.

## Main results

For every function satisfying Mathlib's actual `Partrec` predicate (on a
finite-arity vector of natural numbers), the project now proves:

* [`partrec_universal`](Carneiro/Partrec.lean): a compiled finite binary
  table and its UMC graph exist **before** choosing the input, absolute
  placement, or admitted barrel schedule. Mathlib evaluation has an answer
  iff a raw native terminal is reached. It has no answer iff every finite
  native call prefix exists (no abstract deadlock).
* [`PartrecBridge.complete` and `PartrecBridge.sound`](Carneiro/Partrec.lean):
  every actual source output has a native terminal trace, and every raw native
  terminal has a real source output. The relation retains the entire source
  configuration and exact final UMC store. A false or invalid sink cannot be
  hidden by a decoder.
* [`partrec_fixed_universal`](Carneiro/Fixed.lean): the same fixed interpreter
  graph `lineWire` handles every such function. Only its initial inscription
  changes. Mathlib's finite blank tape gives an explicit initial-support
  bound, not a bound on runtime or working memory. Raw halting and progress
  are equivalent again. `fixed_decode_iff` additionally gives exact decoded
  output correspondence for the binary TM0 layer, relative to the final head.

The mathematical claim is about UMC's discrete one-barrel model, not a
guarantee about unmodified stock VTech hardware. It uses the same proved
`pair` device and schedule laws as the original FUN proof.

## What we reuse

The upstream dependency is the unmodified **Mathlib v4.24.0**, commit
`f897ebcf72cd16f89ab4577d0c826cd14afaafc7` (Apache-2.0), matching the
existing UMC Lean 4.24.0 toolchain. No upstream source is copied or modified.

| Step | Actual upstream proof |
|---|---|
| Standard `Partrec` → finite-arity partial-recursive basis | [`Nat.Partrec'.of_part`](https://github.com/leanprover-community/mathlib4/blob/f897ebcf72cd16f89ab4577d0c826cd14afaafc7/Mathlib/Computability/Halting.lean#L386-L406) |
| Partial-recursive function → executable list program | [`ToPartrec.Code.exists_code`](https://github.com/leanprover-community/mathlib4/blob/f897ebcf72cd16f89ab4577d0c826cd14afaafc7/Mathlib/Computability/TMConfig.lean#L261) |
| List program → TM2 stacks, exact evaluation and finite support | [`PartrecToTM2.tr_eval`](https://github.com/leanprover-community/mathlib4/blob/f897ebcf72cd16f89ab4577d0c826cd14afaafc7/Mathlib/Computability/TMToPartrec.lean#L919), [`tr_supports`](https://github.com/leanprover-community/mathlib4/blob/f897ebcf72cd16f89ab4577d0c826cd14afaafc7/Mathlib/Computability/TMToPartrec.lean#L1253) |
| TM2 → TM1 | [`TM2to1.tr_respects`](https://github.com/leanprover-community/mathlib4/blob/f897ebcf72cd16f89ab4577d0c826cd14afaafc7/Mathlib/Computability/TuringMachine.lean#L677) |
| TM1 → binary TM1 | [`TM1to1.exists_enc_dec`](https://github.com/leanprover-community/mathlib4/blob/f897ebcf72cd16f89ab4577d0c826cd14afaafc7/Mathlib/Computability/PostTuringMachine.lean#L849), [`tr_respects`](https://github.com/leanprover-community/mathlib4/blob/f897ebcf72cd16f89ab4577d0c826cd14afaafc7/Mathlib/Computability/PostTuringMachine.lean#L1056) |
| Binary TM1 → binary TM0 | [`TM1to0.tr_respects`](https://github.com/leanprover-community/mathlib4/blob/f897ebcf72cd16f89ab4577d0c826cd14afaafc7/Mathlib/Computability/PostTuringMachine.lean#L741) |
| Refinement composition and preservation/reflection of halting | [`Turing.Respects`, `tr_eval`, `tr_eval_rev`](https://github.com/leanprover-community/mathlib4/blob/f897ebcf72cd16f89ab4577d0c826cd14afaafc7/Mathlib/Computability/PostTuringMachine.lean#L194-L258) |

The actual Mathlib theorem dependencies, including the support proofs, are
checked in [Audit.lean](Carneiro/Audit.lean). This is not a paper reference
substituting for a Lean proof. No external conditional universality theorem
or assumed refinement is used. We do not claim endorsement by the original
authors or Mathlib maintainers.

## The small new bridge

Mathlib's TM0 instruction either moves *or* writes. UMC's ordinary binary
instruction writes *and* moves. There is a finite, exact translation:

| Source instruction | UMC action(s) |
|---|---|
| move left or right | write back the symbol just read, move in the specified direction |
| write bit | write the bit, move right into a return state; preserve the neighbor, move left |
| halt | halt, no additional ordinary step |

The return state cannot halt. For a source finite control of size `n`,
the target has `2n` states. This preserves every tape symbol except the
requested write and restores the head after a write-only instruction.
The relation uses Mathlib's own `Tape.nth` at relative coordinates; the
existing Mathlib `Tape.move_*_nth` and `Tape.write_nth` lemmas prove the
translation. We deliberately distinguish absolute UMC coordinates from
Mathlib's relative tape.

Mathlib intermediate machines may have infinite label *types*, but their
proved finite support is what matters. `FiniteSupport.lean` enumerates
that support and proves transition equivalence. The existence theorem uses
classical choice for the alphabet/label enumeration, as does the upstream
compiler. It is a mathematical finite-table existence result: it is **not**
a claim of an executable extractor from arbitrary opaque Mathlib functions,
nor a performance or physical-layout benchmark.

## Files

| File | Responsibility |
|---|---|
| [BinaryTM0](Carneiro/BinaryTM0.lean) | Local proof and Mathlib's actual refinement interface |
| [Barrel](Carneiro/Barrel.lean) | Exact ordinary run ↔ Mathlib evaluation ↔ raw barrel terminal, progress |
| [FiniteSupport](Carneiro/FiniteSupport.lean) | Finite-state reindexing of effectively finite TM0 |
| [TM2](Carneiro/TM2.lean) | Compose the real three upstream compiler passes and finite support proofs |
| [Partrec](Carneiro/Partrec.lean) | Connect to standard partial recursive functions, source output soundness and completeness |
| [Fixed](Carneiro/Fixed.lean) | Independently connect the fixed interpreter, finite initial support, decoder correspondence |
| [Witnesses](Carneiro/Witnesses.lean) | Concrete write/incorrect-bit rejection, divergent loop, Mathlib successor and fixed-line witnesses |
| [Audit](Carneiro/Audit.lean) | Compile-time axiom and actual dependency audit |

The positive and negative witnesses are kernel-checked, including the
Mathematical successor computation 4 → 5 under every schedule and a
source program that never halts. They are constructive trace/refinement
facts in the formal models, not evidence of a full-size physical run.

## Reproduce

Use Lean 4.24.0 on PATH. From the repository root:

```sh
./carneiro/check.sh
```

The script checks the exact Mathlib Git revision, downloads only its
required official cached build artifacts, builds the two existing UMC
proof targets, and compiles every adapter module into an empty temporary
directory with warnings as errors. It checks all adapter definitions
and theorems for standard axioms, and verifies that the compiled theorem
reaches the existing upstream theorems and the native UMC proof.

An existing unmodified pinned Mathlib checkout may be supplied via
`MATHLIB_DIR`. Use `CARNEIRO_SKIP_CACHE=1` only if the required Mathlib
artifacts already exist. No root package manifest or proof is changed.

See [verification receipt](evidence/verification.log) and
[source/dependency manifest](evidence/SHA256SUMS).

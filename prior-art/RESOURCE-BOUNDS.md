# Parametric primitive-cost comparison

These results compare two particular certified compilations, with literal basis translation. They neither establish global minimality nor mechanically measured efficiency. The Bickford-side graph is the independent ring-based completion, not the recovered historical Bickford machine.

## Exact local costs

Let n>0 be the number of binary source states, q∈{0,…,n−1} the state index and b the scanned bit. Compare source tables with a common halt convention: an absent instruction leaves b unchanged and exits. An ordinary instruction writing the old bit follows the same correction case as a halt.

| Operation | Bickford native double crossings | Bickford literal S/L crossings | UMC Direct native S/L crossings |
|---|---:|---:|---:|
| Bit changes | 9n+8 | 18n+16 | 25+20q |
| Bit unchanged (including halt) | 18n+16 | 36n+32 | 60+40q |

The Lean statements `bick_local_exact`, `umc_local_exact`, `halt_costs` use the certified native `cell_correct` and `Direct.instruction_exact` results. `desired_agrees` proves the same source table requires the same write. Bickford crosses its 3n-mouth ring once or twice. UMC searches its state-indexed marker arrangement; cost depends on the numbering of the current source state. Literal double-to-S/L replacement uses two visits as verified previously. Counts exclude wire-only events, transport, energy and all engineering costs.

## Pointwise ranking in S/L units

UMC Direct is strictly cheaper iff:

- Changed bit: **20q+9 < 18n**. Equality is impossible by parity.
- Unchanged bit: **10q+7 < 9n**. Equality occurs iff 10q+7 = 9n.

These are Lean theorems (`changed_lt_iff`, `changed_ne`, `unchanged_lt_iff`, `unchanged_eq_iff`), not empirical fits.

| Uniform condition over every admissible q | Exact condition |
|---|---|
| UMC strictly cheaper for changed writes | n≤5 |
| UMC strictly cheaper for unchanged writes | n≤2 |
| UMC no more expensive for unchanged writes | n≤3 |

For **every n≥6**, changed writes include indices favoring opposite directions. For **every n≥4**, the same holds for unchanged writes. The mixed-family theorems `changed_mixed_every` and `unchanged_mixed_every` construct these indices directly.

Examples using S/L crossings:

- n=6,q=5, changed: Bickford literal 124 vs UMC 125.
- n=4,q=3, unchanged: Bickford literal 176 vs UMC 180.
- n=3,q=2, unchanged: 140 vs 140, exact tie.
- n=1,q=0, changed: Bickford literal 34 vs UMC 25.

The first two have actual table witnesses: `alwaysChange` writes the complementary bit and moves right; `alwaysKeep` writes the original bit and moves right. `changed_witness` and `unchanged_witness` derive native Bickford executions and the corresponding exact UMC cost. They are valid local instructions with a right neighbor installed, not unsupported numerical comparisons.

## Literal double-switch units

The reverse S/L-to-double translation merges the output rails of one mouth. Under this translation Direct retains its native visit count, while the Bickford side uses half the S/L literal costs. UMC Direct is strictly cheaper iff:

- Changed bit: 20q+17 < 9n.
- Unchanged bit: 40q+44 < 18n.

`double_changed_lt_iff`, `double_unchanged_lt_iff` and `double_counterexamples` establish these claims. No inequality in one basis proves an implementation-independent ordering.

## Entire instruction-path profile

For a given actual finite source path (including final halt if present), let C=number of changed writes, U=number of unchanged writes, R_C=sum of zero-based state indices at changed writes, R_U=sum of zero-based state indices at unchanged writes. Exact summed native S/L crossings from the local contracts are:

    Bickford literal = (18n+16) C + (36n+32) U
    UMC Direct       = 25 C + 60 U + 20 R_C + 40 R_U

`bick_path_formula`, `direct_path_formula`, `path_comparison` verify the algebraic aggregation over arbitrary indexed row lists. The profile accounts for rows of a real source execution, not a claim that any arbitrary row sequence is an executable path. Existing native first-exit and board simulations supply that premise. The native UMC cost can change under semantics-preserving state renumbering; this Bickford ring cost depends only on numbers of changed and unchanged writes.

The previous shared unary-erasure example has n=3, C=1, U=4, R_C=1, R_U=3, giving Bickford literal 630 and UMC 405. Those numbers already have direct primitive-level execution certificates.

## Verification

Run `lake env lean ResourceBounds.lean` using Lean 4.24.0. All audited proofs depend only on standard Lean axioms (propext, Quot.sound and, for some arithmetic equivalences, Classical.choice), or no axioms.

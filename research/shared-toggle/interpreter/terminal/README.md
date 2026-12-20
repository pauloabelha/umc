# Minsky post-halt terminal screen

Checked Margenstern's [primary correction, §2.2.1 and Lemma 1](https://arxiv.org/pdf/1304.6316#page=4)
against the pinned primary Minsky table. The repeated tag pass can
rewrite terminal data even after the nominal halt marker is appended.
Use his construction: make terminal letters self-duplicate in pairs,
emit a fresh marker pair followed by a distinguished padding terminal
on the source halt production, and make the marker the unique true
halt production. The test implementation gives padding its own letter,
so the decoder drops a pad pair without knowing the output length or
expected symbols. Initial tape remains a finite inscription.

| Intended terminal token sequence | Protected halt steps | Protected decoded | C→BB ablation decoded |
|---|---:|---|---|
| B,C | 92,140 | B,C | B,B |
| B,C,B | 126,525 | B,C,B | B,B,B |
| C | 38,074 | C | B |

These are three test tag programs, each starting with H,B and emitting
one short paired terminal word (including one odd length); the full
Turing run must then perform the last passes. An independent plain
2-tag interpreter uses the same rules, and its canonical projected
terminal output matches the protected Turing result. The negative
keeps the sizes and all other instructions, but lets C be rewritten
into BB. All three ablations damage the posthalt output. A naive
whole-tail parser also fails even for protected inputs: the first
y-block at halt is a residual one-letter header, not a terminal code.

The runnable decoder is an observed bounded format: on these six
runs, strip initial zero garbage in the data region and the observed
residual yA or yAA header, require final A, parse terminal y-block runs,
remove any leading pad pair, and collapse matching symbol pairs. The
header shape is from the final tape, not a theorem about every encoded
source program. AAA in the primary analysis describes an intermediate
marker, not a literal invariant post-halt gap (see raw residues).
The odd input is decoded as its logical symbols, not exact raw tag length.

Run python3 terminal.py. This screen is not an arbitrary-source Turing
program test and does not establish the full decoder, program compiler,
or general halt equivalence. Next: a known source computation through
Minsky §14.6's tag compiler with a nonterminal phase and another alphabet order.

# Pinned candidate: Minsky's four-symbol, seven-state interpreter

Use Marvin Minsky, *Computation: Finite and Infinite Machines* (1967),
§14.8.1, printed pp. 277–280 ([author's exposition and Table 14.8-1](https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf#page=25)).
The transcription is in minsky.py. Cross-checked symbol/state cases
against Maurice Margenstern's [Table 4 and independent technical analysis in §2.2.1](https://arxiv.org/pdf/1304.6316#page=4).
For this project pin these versions, not a differently encoded universal rule.
The supplied executable is a reference only and has no influence over marble routing.

Tape alphabet 0 (blank), 1, y, A, indexed by signed integers. Start
in q2 on the first y of the encoded tagged word; q3 reading 0 halts.
The printed example figure labels the very first marking position q1,
but Minsky's explicit convention is q2, which takes the same action as q1
on that initial y. All other 27 cases have an explicit write/move/state.

The finite input is obtained by separately compiling a machine's table
to a finite 2-tag program (Minsky §14.6), and coding its finite input as a
tag word. For a tag program with rule lengths n_i, use
N_i = 1 + sum_{j<i} n_j; ordinary production i is 11 followed by the
reverse sequence of successor codes 0^{N_a} separated by 01. Special
halt production 110101 consumes nominal length 3 in this indexing.
Lay out reversed production blocks then 11 then the tag word (each
letter y^{N_a}, separated by A), with 0 outside this finite inscription.
No periodic prefill, no lookahead, and no one-sided truncation implicit.
The included smoke encoder is limited to nonempty ordinary productions,
one halt, and nonempty input. Running python3 minsky.py reproduces the
printed example's symbols 222→223→323, then halts at q3/0 after 1,929
primitive TM instructions, recorded in run.log.

**Decoder gate:** Don't decode the last recognizable instantaneous word
as final. The original machine's halt marker triggers a last tag pass
that can destroy part of a naive output before the machine halts.
Margenstern gives a concrete output-preserving construction: introduce
a disjoint terminal alphabet, have terminal symbols self-duplicate, and
append a halting marker pair followed by a terminal padding letter.
Use the paired source configuration representation in his proof, decode
the terminal tail after AAA at halt, and recover unary counts for the
left and right parts of the source tape (remove the possible parity
padding per Lemma 1). This is a candidate for our precise end-to-end
encoding/decoding gate, not implemented or validated by the example.
Before admission, construct one source machine which halts with an
independently known nontrivial output; reproduce the exact repaired
terminal trace and write the decoder, plus a separately bounded loop
test and both edge-overflow tests.

**Port obligations:** seven logical incoming state identities, four
symbol conditions per state (28 cases, incl. one halt), and nine
direction/state continuation combinations (left to q1,q2,q3,q4,q7 and
right to q2,q5,q6,q7), plus halt. If each neighbor must reach via separate
sides, these imply nine directed arrival lanes before combining
q2 and q7 arrivals with explicitly diagnosed passive merges; not a
physical minimum. Store one four-way symbol, which requires two bits
if binary (not yet physically qualified). Current demonstrated ideal
cell has two logical inlets, two symbols and three nonterminal
continuation combinations, not enough to implement this table.
Multiway read, independently addressed writes, and commuting
bidirectional connections remain gates. The existing Nat tape at zero
does not directly realize this signed-coordinate interpreter; extend
with blank cells on both ends or flatten an explicit zig-zag layout.

Alternative if output encoding delays this candidate: compare a longer
literal interpreter from Minsky Chapter 7 or a primary Rogozhin
construction. Do not substitute a weak machine with infinitely
periodic background just to reduce the dimensions. Neither alternative
is pinned or qualification-tested here.

Primary PDF pin (SHA-256): Minsky MIT chapter
`7a6a20563b0e1054b84d2cd174721d94f0878964447840c87d093e4f8b123331`;
Margenstern arXiv PDF
`177342570015e80024b8268ac31722932231347285ccec57aa6b34c7e6a210f6`.

# Citation and review ledger

## Human checks before attributing results

- **UNVERIFIED — [Harel, JACM 1986](https://doi.org/10.1145/4904.4993).** Inspect the full text for the actual theorem, reduction type, input convention and fairness hypotheses. Metadata and the abstract are insufficient. No Harel theorem is used in the manuscript.
- **UNVERIFIED — [Cairns, 2018 journal version](https://doi.org/10.1137/16M1091964).** Compare wording, numbering and halting conventions with the preprint before citing the journal version. The text cites v2 only.
- **UNVERIFIED — full text of the gap-shift paper mentioned in the referee report.** Check its distance convention before adding a comparison. Appendix F derives the forbidden words and entropy directly and does not rely on this source.
- **UNVERIFIED — priority and general minimality.** No priority claim is made. The private-witness proof in Appendix G does not apply to arbitrary monitors. Independently review the transient extension, machine-to-track compiler and fairness transfer before treating the paper as ready for submission.

## Texts used

| Passage | Use and limit |
|---|---|
| [Dudenhefner, FSCD 2022](https://doi.org/10.4230/LIPIcs.FSCD.2022.16), Definition 2, Problem 5, Theorem 6 | Two-counter undecidability. Alone this does not establish completeness under many-one reductions. |
| [Dudenhefner, CSL 2022](https://doi.org/10.4230/LIPIcs.CSL.2022.18), §2, Definition 1, Problem 2, Lemma 3 | The explicit many-one reduction. Section 9 supplies initialization, zero fallthrough, positive jump and drains for out-of-range labels. |
| [Alur, dissertation](https://www.cmi.ac.in/~madhavan/courses/qath-2015/reading/alur-phd.pdf), §3.4.1, printed p. 64, Lemma 3.40 | Recurrence hardness for visits to instruction 1 from (1,0,0). The zero-decrement convention is implicit. Section 10 also uses the recursive chain formulation on that page. Membership is proved separately. |
| [Hjorth](https://logic.ucla.edu/greg/vienna.pdf), §4, Lemma 4.1 and Theorem 4.2 | The theorem bounds recursive trees without branches. Section 12 uses schedules as nodes so membership can be replayed. |
| [Holroyd, Levine and Winkler](https://arxiv.org/pdf/1511.00422), §§2.1–2.2, Theorems 2.4–2.5 | Recurrent local responses have periodic remainders from zero. General finite processors have only eventual periodicity. |
| [Bond and Levine I](https://arxiv.org/pdf/1309.3445), Lemmas 4.3–4.4, and [II](https://arxiv.org/pdf/1409.0169), Definition 4.7, Theorem 5.6, §7 | Finite comparisons, finite all-input problem and pointwise versus global finiteness. Section 1 proves its own infinite-support budget comparison. |
| [Cairns v2](https://arxiv.org/pdf/1508.00161), §§2.5–2.5.1 | The conjecture is about a periodic grid. The unary statement does not impose recurrence. |
| [Lupercio v1](https://arxiv.cnoctave.top/pdf/2612.09288), Corollary 1.2 | Vertex prediction only, used for context in Section 15. |

The companion manuscript [M] supplies provenance for earlier constructions. This paper includes the necessary arguments. The referee report is a historical review of the inputs listed in [inputs.sha256](audit/inputs.sha256).

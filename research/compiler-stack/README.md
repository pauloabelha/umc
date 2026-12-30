# The Verified Stack

**Universal Marble Computer** · Compiler and systems technical report · 20 pages

[Report](The-Verified-Stack.pdf) · [Generator](../vtech/papers/umc-series/technical/build.py) · [Printed-trace checker](../vtech/papers/umc-series/technical/verify_printed_pdf.py) · [Proof registry](../verified-stack/README.md) · [Research index](../README.md)

Follow a program from MarbleC through Marbly and UMC-IR to the one-barrel network. Page 18 describes an earlier staging snapshot. The [integration audit](../verified-stack/evidence/main-integration-2026-12-26/REVIEW.md) records the later state of the checkout.

| Evidence | Scope |
|---|---|
| [Gate 0](../verified-stack/GATE0-EVIDENCE.md) | General refinement and replay theorems under the specified premises. Concrete evaluation of receipts does not supply a kernel proof that this instance satisfies those premises. |
| [Gate 1A](../verified-stack/GATE1A-PROOF-INDEX.md) | Instruction-level results for the abstract CPU under the documented hypotheses. The concrete CPU acceptance run is executable evidence. |
| Printed trace | Replay all 136 wire rows, 408 destinations and 110 crossings. The program reaches I1 at crossing 94 and HALT at 110, with contact budget 770. |

The next paper needs a precise end-to-end statement, checked instantiation at each compiler boundary and a reproducible evaluation. Commercial hardware remains unqualified. The [student volume](../vtech/papers/stack-student/vol-01/README.md) uses a smaller instruction set.

## Reproduce

Run from this directory with Python, ReportLab, Poppler, DejaVu and Inter installed as described in the [series notes](../vtech/papers/umc-series/README.md). The generator reads the [bit-flip data](../vtech/lab/vertical-slices/BitFlipData.lean). Rebuild in a temporary tree to preserve the checked-in PDF.

```sh
(
  set -eu
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  mkdir -p "$work/papers/umc-series" "$work/lab/vertical-slices"
  cp -R ../vtech/papers/umc-series/technical "$work/papers/umc-series/"
  cp ../vtech/lab/vertical-slices/BitFlipData.lean "$work/lab/vertical-slices/"
  python3 "$work/papers/umc-series/technical/verify_printed_pdf.py"
  python3 "$work/papers/umc-series/technical/build.py"
  python3 "$work/papers/umc-series/technical/verify_printed_pdf.py"
  pdftotext -layout The-Verified-Stack.pdf "$work/original.txt"
  pdftotext -layout "$work"/papers/umc-series/technical/*.pdf "$work/rebuilt.txt"
  cmp "$work/original.txt" "$work/rebuilt.txt"
)
```

# Fixed-Wiring edition: merge illustration

Page 12 now defines a merge as a stateless many-inlet/one-outlet junction,
with independent arrivals, not a device that combines two marbles.
The before-and-after wiring diagram deliberately uses two separately
colored approach tracks but the same orange marble in each alternative
execution. Both histories produce the same data poses and inlet at A.
After the flip, the same left outlet must lead to one fixed destination.
The two contrasting wirings show why one cannot pick both continuations.

Original 54-page artifact: [exact prior PDF at 27890d6](https://github.com/pauloabelha/umc/blob/27890d6e3c4d069d3ebee76f9ec1ca83877fbac8/research/vtech/papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf),
SHA-256 f6a7a349e44f73eb84476f8fd501e8320cb98657b4270c1eec31907e03373ce0.

Reproduce the page replacement using Python, ReportLab, pypdf, DejaVu and
Inter fonts:
```sh
python build_merge_page.py ORIGINAL.pdf REVISED.pdf
```
The other 53 pages' rendered pixels and all 54 pages' link coordinates,
targets and destinations were independently compared using PyMuPDF; all
matched. The revised page was rendered and visually inspected. This edit
does not change the modeled components or certify physical stock merges.

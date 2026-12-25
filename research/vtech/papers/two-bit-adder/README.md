# Two numbers, five toggles, one marble

Student companion for the two-bit placed component candidate at Git revision
5ee2a4280a07056899096457b91a56af565f4376. Mathematical proof, exact trace, 3D
parts/cutaway and L5–L0 comparison. The model is not stock-fit qualified.

- Read UMC-Two-Bit-Adder-Student.pdf.
- The direct model is separate from the Marbly-8 CPU and its Lean-verified L1
  refinement. No physical trial or new Lean theorem is asserted.
- PDF source: make_paper.py (Python, ReportLab, DejaVu Sans installed).
- The four PNG assets are fixed snapshots of the source model, not a separate
  invented assembly. parts.png and lattice.png are captures of the exact same
  machine at A=2, B=3 before release, same camera.
- For the projection JSON, run `node extract-model.mjs > part-projections.json`
  from this directory (repository checkout required), then `python render_parts.py`
  (NumPy, Matplotlib). The toggle cutaway deliberately makes the housing translucent.
- Rebuild PDF with `python make_paper.py`. Run the model regression from repo root:
  `node research/vtech/lab/test-collector-adder2.mjs`.

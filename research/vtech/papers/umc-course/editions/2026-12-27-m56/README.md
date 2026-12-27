# M56 physical bridge (27 December 2026)

The 57-page revision replaces printed page 13 with the barrel interface and adds
14A (material sorter), 14B (candidate M56 subcomponents and actual replay frame),
14C (trace and parameter studies). All other substantive pages retain their
rendered content. Page 3 and the page-16 return link are updated; original page
numbers are preserved and the PDF page labels identify 14A-C.

Rebuild from the prior published 54-page PDF at commit
e6d4bdaa9fcb404d9b139b9d1e0afbe9df5fd687 using
`python build_m56_course.py ORIGINAL.pdf REVISED.pdf`. The original PDF
SHA-256 is b1319090404b65eb5d8f6a568ef7a6411965f23e19da0c4b342487f7005736b3.
The frame is a rendering of the Rapier trajectory recorded in the lab/m56
evidence, not a verified stock assembly. No proof or physical qualification
claim changes.

The new [interactive model](https://umc-rust.vercel.app/research/vtech/lab/m56/index.html)
uses the same frozen model parameters; all raw trials and replays are in
research/vtech/lab/m56/evidence.zip.

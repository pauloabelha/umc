# Can Marble Rush compute anything? — student companion

22-page chapter-per-page pedagogical companion, independently written from the UMC Constitution, current README, STOCK.md, One-Barrel manuscript and verified native construction. Baseline: main 2f4d19b9d8f7de0ae236949ccd9462225a02a00f (Dec 24 2026). This is a conditional ideal model, not a stock-kit universality claim. No repository source, mechanical experiment or threshold has been changed.

Build on a complete TeX Live installation with TikZ, Latin Modern fonts, fancyhdr, AMS and hyperref:

    ./build.sh
    sha256sum -c SHA256SUMS

The PDF is prebuilt. In this environment the provided TeX Live search roots and already installed format were set by build-cloud.sh; on an ordinary complete install use build.sh. Two-pass compilation completed, no overfull boxes, undefined-reference or font warnings. All 22 pages rendered in Poppler and visually inspected in four contact sheets; the two final revised pages were rendered again in isolation. Maths and netlist follow source names; the authoring run did not separately rebuild the native Lean project. Parent independently reproduced the room replay and batch graph.

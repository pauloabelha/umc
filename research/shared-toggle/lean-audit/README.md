# Clean Lean replay

Run `bash replay.sh` with Lean and Lake 4.24.0 on PATH. The script
builds the eight existing Lake projects in a scratch copy with no
`.lake` caches. It does not download external dependencies. The
receipt records the reported dependencies of the audited declarations.
These are Lean checks of the formal models, not physics qualification.

`receipt.txt` captures this run with wall-time numbers removed so it is
useful for comparison. Other machines may report a different scheduling
order. Proofs depending on Lean's standard `Classical.choice` are
identified within the receipt; no custom assumptions are introduced by
the replay.

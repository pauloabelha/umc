Keep the prior historical write-zero/right fixture program byte-for-byte
in its rule order and use the literal Minsky 7×4 interpreter/encoder.
Test n=1, m=0/1, neither previously run at this source checkpoint.
For each input require the first structural ready image after every
deletion to match an independent literal tag trace, exact 11/12
source steps, and a final left block of five a_p and right block of
one b_p, with the correct headers of matching parity. Check the
observer only; do not use it to advance or influence the machine.
If 5,000,000 table steps per input are insufficient, report the cap
separately from halt or divergence; do not extend it in this run.

Use one fixed Q/X/Y program derived from linked-writes with terminal cleanup.
At E*:A append H H PAD; E*:a appends ONE ONE for each remaining left
pair; E*:B appends END END. All three terminal data symbols duplicate
themselves. The unique H is the historical explicit halt production.
Input right counters 0,1 must execute their two linked writes, reach
source H on a word with at least two symbols, and halt in the pinned
table by an undefined transition. Compare first structural checkpoints
through source H when visible, plus decode the actual final tape using
the protected terminal convention: residual yA/yAA, optional paired PAD,
then paired data. Output must be ONE,END or END respectively.
Cap at 60 million table steps per trial. For the capacity control use the
same even inscription but only the interval [0, initial last address];
stop only on a transition beyond the interval. Report caps, mismatch,
and actual halt separately. No runtime production edits or observer
steering. Neither finite-table nor capacity cases claim a marble route.

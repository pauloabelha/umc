First topology failed the frozen complete-state check on old-zero. The local
value reader flips, so an old-zero read needs an additional blind restore
route to leave the reusable value latch at zero. Old-one reads naturally
clear the latch. Freeze this revised topology; all criteria stay unchanged.
Observer correction: the two V.* payload sites encode the old value. V.D.* duplicator auxiliary sites must match ready state, not the payload. No circuit change.

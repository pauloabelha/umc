import BitFlipData
open PriorArt.FullImportCheck UMC.Stack.BitFlip

/- The kernel-checked general theorem is conditional on acceptance.
   CheckBitFlip.lean evaluates these concrete receipts; this audit does
   not turn executable acceptance into a kernel proof. -/
#print axioms replayCheck_sound
#print axioms replayCheck_native
#print axioms replayCheck_native_from_rest

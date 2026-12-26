import BitFlipData
open PriorArt.FullImportCheck UMC.Stack.BitFlip
#eval check circuit
#eval [receipt000,receipt001,receipt010,receipt011,receipt100,receipt101,receipt110,receipt111].all (replayCheck circuit)
#eval [receipt000,receipt001,receipt010,receipt011,receipt100,receipt101,receipt110,receipt111].map (fun r => r.events.size)

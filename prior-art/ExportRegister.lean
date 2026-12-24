import RegisterBlueprint
open Lean MarbleCore.RegisterCell

def main : IO Unit := IO.println (Json.mkObj [
  ("routes",toJson routes),
  ("entries",toJson ([entryMap 0,entryMap 1,entryMap 2].map Fin.val)),
  ("ready0",toJson (readyState false)),
  ("ready1",toJson (readyState true))]).compress

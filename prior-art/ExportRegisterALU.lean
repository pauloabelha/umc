import Lean
import RegisterALUData
open Lean MarbleCore.RegisterALUData
def main : IO Unit := IO.println (Json.mkObj [
  ("routes",toJson routes),("entries",toJson entries),
  ("markerReady",toJson markerReady),("continuation",toJson continuation)]).compress

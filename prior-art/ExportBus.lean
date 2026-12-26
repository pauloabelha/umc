import BusData
import Lean
open Lean MarbleCore.BusData

def main : IO Unit := IO.println (Json.mkObj [
  ("routes",toJson routes),("entries",toJson entries),("initialTemplate",toJson initialTemplate),
  ("ramPortProjection",toJson ramPortProjection),("ramExitProjection",toJson ramExitProjection),
  ("aluExitProjection",toJson aluExitProjection)]).compress

import RegisterLogicWordTyped
open MarbleCore.RegisterLogicWord

def emit : IO Unit := do
  for w in List.range' 1 24 do
    IO.println (toString w ++ "|" ++
      String.intercalate "," ((List.ofFn (fun p : Fin (4+9*w) => publicCursor w p)).map toString))
#eval emit

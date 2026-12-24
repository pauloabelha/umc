import RegisterLogicWord
open PriorArt Certificate MarbleCore.RegisterLogicWord

def cursorCode : Position → Int
  | .inlet i p => Int.ofNat (2*i+p)
  | .exit e => -(Int.ofNat (e+2))
def csv {α : Type} [ToString α] (xs : List α) : String :=
  String.intercalate "," (xs.map toString)
def row (w : Nat) (s : String) : IO Unit := IO.println (toString w ++ "|" ++ s)
def emit : IO Unit := do
  for w in List.range' 1 24 do
    row w ("wire|" ++ csv ((wordCircuit w).sites.flatMap fun s => s.wires.map cursorCode))
    row w ("entry|" ++ csv [cursorCode (entryArith w .add false),
      cursorCode (entryArith w .add true),cursorCode (entryArith w .sub false),
      cursorCode (entryArith w .sub true)])
    row w ("initial|" ++ csv (load w (fun _ => false) (fun _ => false)))
    for i in List.range w do
      row w ("A|" ++ toString i ++ "|" ++ csv (load w (fun x => x==i) (fun _ => false)))
      row w ("B|" ++ toString i ++ "|" ++ csv (load w (fun _ => false) (fun x => x==i)))
#eval emit

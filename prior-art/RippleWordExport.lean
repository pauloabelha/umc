import RippleSeries

open PriorArt Certificate RippleWord

def cursorCode : Position → Int
  | .inlet i p => Int.ofNat (2*i+p)
  | .exit e => -(Int.ofNat (e+2))

def row (w : Nat) (v : String) : IO Unit :=
  IO.println (toString w ++ "|" ++ v)

def csv {α : Type} [ToString α] (l : List α) : String :=
  String.intercalate "," (l.map toString)

def emit : IO Unit := do
  for w in List.range' 1 24 do
    row w ("wire|" ++ csv ((blueprint w).sites.flatMap fun s => s.wires.map cursorCode))
    row w ("entry|" ++ csv [cursorCode (entry w false),cursorCode (entry w true)])
    row w ("initial|" ++ csv (load w (fun _ => false) (fun _ => false)))
    for i in List.range w do
      row w ("A|" ++ toString i ++ "|" ++ csv (load w (fun x => x==i) (fun _ => false)))
      row w ("B|" ++ toString i ++ "|" ++ csv (load w (fun _ => false) (fun x => x==i)))
#eval emit

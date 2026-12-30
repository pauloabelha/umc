import Decide
open Strip
namespace Examples
def small (D E : Device 1) (n : Nat := 1) : Board 1 := ⟨fun _ => D,fun _ => E,fun _ => n⟩
def out : Device 1 := ⟨0,.stop,[]⟩
def east : Device 1 := ⟨0,.right 0,[]⟩
def west : Device 1 := ⟨0,.left 0,[]⟩
def closedLoop : Device 1 := ⟨0,.here 0,[]⟩
def barrel : Device 1 := ⟨1,.stop,[]⟩
def cases : List (Board 1 × Bool) :=
 [(small out east,true),(small east east,false),(small east west,false),
  (small east ⟨0,.right 0,[.left 0]⟩,false),
  (small ⟨0,.right 0,[.stop]⟩ west,true),
  (small closedLoop out,false),(small barrel east,false),
  (small barrel east 2,true),(small barrel east 3,false),
  (small east barrel 4,true),(small east barrel 3,false),
  (small east east 0,true)]
def outcomes := cases.map fun (B,expected) => ((timeToDecision B).val, solve B, expected)
#eval outcomes
#guard cases.all (fun (B,expected) => solve B == expected)
-- Every visited vertex has a path to the unique exit in this escaping example.
def escaping := small ⟨0,.right 0,[.stop]⟩ ⟨0,.right 0,[.left 0]⟩
#guard !dead escaping (0,0) && !dead escaping (1,0)
#guard escape escaping (history escaping 2)
#guard !solve escaping
end Examples

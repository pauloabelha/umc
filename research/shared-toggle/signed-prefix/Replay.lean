import Signed

namespace FixedNeighbor.SignedReplay
abbrev Sym := Fin 4
abbrev Control := Fin 7

structure Config where
  head : Int
  control : Control
  tape : Int → Sym

def row (c : Config) : Nat := 4*c.control.val + (c.tape c.head).val

theorem row_bound (c : Config) : row c < 28 := by
  have h := c.control.isLt
  have h' := (c.tape c.head).isLt
  unfold row
  omega

theorem row_control (c : Config) : row c / 4 = c.control.val := by
  have h := (c.tape c.head).isLt
  unfold row
  omega

theorem row_symbol (c : Config) : row c % 4 = (c.tape c.head).val := by
  have h := (c.tape c.head).isLt
  unfold row
  omega

theorem output_bounds (n : Nat) (h : n < 28) : (oracle[n]!).1 < 10 ∧ (oracle[n]!).2 < 4 := by
  have e :
      n = 0 ∨ n = 1 ∨ n = 2 ∨ n = 3 ∨ n = 4 ∨ n = 5 ∨ n = 6 ∨ n = 7 ∨
      n = 8 ∨ n = 9 ∨ n = 10 ∨ n = 11 ∨ n = 12 ∨ n = 13 ∨ n = 14 ∨ n = 15 ∨
      n = 16 ∨ n = 17 ∨ n = 18 ∨ n = 19 ∨ n = 20 ∨ n = 21 ∨ n = 22 ∨ n = 23 ∨
      n = 24 ∨ n = 25 ∨ n = 26 ∨ n = 27 := by omega
  rcases e with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl |
      rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl |
      rfl | rfl <;> decide +kernel

def output (c : Config) : Nat := (oracle[row c]!).1

def outputSymbol (c : Config) : Sym :=
  ⟨(oracle[row c]!).2, (output_bounds (row c) (row_bound c)).2⟩

def write (c : Config) (x : Int) : Sym :=
  if x = c.head then outputSymbol c else c.tape x

inductive Direction where
  | left | right
deriving DecidableEq

def instruction : Nat → Option (Direction × Control)
  | 0 => some (.left,0)
  | 1 => some (.left,1)
  | 2 => some (.left,2)
  | 3 => some (.left,3)
  | 4 => some (.left,6)
  | 5 => some (.right,1)
  | 6 => some (.right,4)
  | 7 => some (.right,5)
  | 8 => some (.right,6)
  | _ => none

def motion : Direction → Int
  | .left => -1
  | .right => 1

def successor (c : Config) (d : Direction) (q : Control) : Config :=
  ⟨c.head + motion d,q,write c⟩

def Fits (lo hi : Int) (c : Config) : Prop := lo ≤ c.head ∧ c.head ≤ hi

def bankMatches (tape : Int → Sym) (s : Store (Address lo hi)) : Prop :=
  ∀ a, s a = initial[(tape a.val).val]!

def initStore (tape : Int → Sym) (a : Address lo hi) : Bank :=
  initial[(tape a.val).val]!

theorem initialized (tape : Int → Sym) : bankMatches (lo:=lo) (hi:=hi) tape (initStore tape) :=
  fun _ => rfl

def actualInlet (c : Config) (fit : Fits lo hi c) : Pos (Address lo hi) Stop :=
  .inlet ⟨c.head,fit⟩ inlets[c.control.val]!

def routeMove (a : Address lo hi) (d : Direction) (q : Control) : Pos (Address lo hi) Stop :=
  match d with
  | .left => left a q.val
  | .right => right a q.val

theorem routeMove_inside (c : Config) (h : Fits lo hi c) (d : Direction) (q : Control)
    (h' : Fits lo hi (successor c d q)) :
    routeMove ⟨c.head,h⟩ d q = actualInlet (successor c d q) h' := by
  cases d with
  | left =>
    have hl : lo ≤ c.head - 1 := h'.1
    simp [routeMove,left,actualInlet,successor,motion,hl] <;> omega
  | right =>
    have hr : c.head + 1 ≤ hi := h'.2
    simp [routeMove,right,actualInlet,successor,motion,hr]

theorem fixed_output_matches (a : Address lo hi) (e : Nat) (he : e < 10) :
    signedLinks a (3332 + e) =
      match instruction e with
      | none => .terminal .halt
      | some (d,q) => routeMove a d q := by
  have h : e = 0 ∨ e = 1 ∨ e = 2 ∨ e = 3 ∨ e = 4 ∨ e = 5 ∨ e = 6 ∨ e = 7 ∨ e = 8 ∨ e = 9 := by omega
  rcases h with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> rfl

theorem signed_source_step (c : Config) (h : Fits lo hi c)
    (s : Store (Address lo hi)) (ready : bankMatches c.tape s) :
    ∃ k, 0 < k ∧ k ≤ 1500 ∧ ∃ s',
      Within (signedWire lo hi) ⟨c.head,h⟩ k (actualInlet c h) s
        (match instruction (output c) with
        | none => .terminal .halt
        | some (d,q) => routeMove ⟨c.head,h⟩ d q) s' ∧
      bankMatches (write c) s' := by
  let a : Address lo hi := ⟨c.head,h⟩
  have rr := signed_transaction a (row c) (row_bound c) s (by rw [row_symbol]; exact ready a)
  obtain ⟨u,v,huv⟩ : ∃ u v, oracle[row c]! = (u,v) := ⟨_,_,rfl⟩
  have he : u = output c := by simp [output,huv]
  have hw : v = (outputSymbol c).val := by simp [outputSymbol,huv]
  rw [huv] at rr
  obtain ⟨k,hk,hpos,s',walk,new,rest⟩ := rr
  rw [row_control,he,fixed_output_matches a (output c) (output_bounds (row c) (row_bound c)).1] at walk
  refine ⟨k,hpos,hk,s',walk,?_⟩
  intro b
  by_cases hb : b = a
  · subst b
    simpa [write,hw,a] using new
  · have hv : b.val ≠ c.head := fun e => hb (Subtype.ext e)
    simpa [write,hv] using (rest b hb).trans (ready b)

#print axioms signed_source_step
end FixedNeighbor.SignedReplay

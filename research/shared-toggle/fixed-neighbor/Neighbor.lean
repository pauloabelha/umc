import Core

namespace FixedNeighbor

abbrev Bank := Tree Bool
abbrev LocalGraph := Tree (Nat × Nat × Nat)

inductive Pos (Cell Terminal : Type) where
  | inlet (cell : Cell) (port : Nat)
  | terminal (sink : Terminal)
deriving DecidableEq
abbrev Store (Cell : Type) := Cell → Bank
abbrev Wire (Cell Terminal : Type) := Cell → Nat → Nat → Pos Cell Terminal

def replace [DecidableEq Cell] (s : Store Cell) (c : Cell) (b : Bank) : Store Cell :=
  fun d => if d = c then b else s d

@[simp] theorem replace_same [DecidableEq Cell] (s : Store Cell) (c : Cell) (b : Bank) :
    replace s c b c = b := by simp [replace]

@[simp] theorem replace_other [DecidableEq Cell] (s : Store Cell) (c d : Cell) (b : Bank)
    (hne : d ≠ c) : replace s c b d = s d := by simp [replace, hne]

theorem replace_twice [DecidableEq Cell] (s : Store Cell) (c : Cell) (b b' : Bank) :
    replace (replace s c b) c b' = replace s c b' := by
  funext d
  by_cases h : d = c <;> simp [replace, h]

/-- 0/1 are the two branch outlets; 2 is the blind-line outlet. -/
def outlet (p : Nat) (b : Bank) : Nat :=
  if p % 2 == 1 then 2 else if b.read 1024 (p / 2) then 1 else 0

def destination (w : LocalGraph) (site branch : Nat) : Nat :=
  let (a,b,c) := w.read 1024 site
  if branch == 2 then c else if branch == 1 then b else a

def changed (p : Nat) (b : Bank) : Bank :=
  let i := p / 2
  b.put 1024 i (!(b.read 1024 i))

theorem advance_eq (w : LocalGraph) (p : Nat) (b : Bank) :
    advance w p b = (destination w (p / 2) (outlet p b), changed p b) := by
  unfold advance destination outlet changed
  dsimp only
  generalize (p % 2 == 1) = x
  generalize b.read 1024 (p / 2) = y
  cases x <;> cases y <;> rfl

/-- Only elaboration uses this resolution. In the deployed graph, each
    (cell, site, outlet) has one fixed destination. -/
def resolve (links : Cell → Nat → Pos Cell Terminal) (c : Cell) (p : Nat) :
    Pos Cell Terminal :=
  if p < 3332 then .inlet c p else links c p

def compile (w : LocalGraph) (links : Cell → Nat → Pos Cell Terminal) : Wire Cell Terminal :=
  fun c site branch => resolve links c (destination w site branch)

/-- Stepping consults a fixed wire with source address + physical outlet.
    Its only state access is the current cell's selected primitive bit. -/
def step [DecidableEq Cell] (wire : Wire Cell Terminal) :
    Pos Cell Terminal → Store Cell → Option (Pos Cell Terminal × Store Cell)
  | .terminal _, _ => none
  | .inlet c p, s =>
    some (wire c (p / 2) (outlet p (s c)), replace s c (changed p (s c)))

theorem embedded_step [DecidableEq Cell] (wire : Wire Cell Terminal) (w : LocalGraph)
    (links : Cell → Nat → Pos Cell Terminal) (c : Cell)
    (hw : ∀ i o, wire c i o = compile w links c i o)
    (p : Nat) (s : Store Cell) :
    step wire (.inlet c p) s =
      some (resolve links c (advance w p (s c)).1,
            replace s c (advance w p (s c)).2) := by
  simp [step, advance_eq, hw, compile]

/-- Global trace whose *proper* positions are actual internal inlet ports
    of the specified source cell. The finishing position is an actual
    fixed-wire destination, not a decision made by the observer. -/
inductive Within [DecidableEq Cell] (wire : Wire Cell Terminal) (c : Cell) :
    Nat → Pos Cell Terminal → Store Cell → Pos Cell Terminal → Store Cell → Prop
  | nil (p s) : Within wire c 0 p s p s
  | more {k p s mid smid fin sfin} (inside : p < 3332)
      (move : step wire (.inlet c p) s = some (mid,smid))
      (rest : Within wire c k mid smid fin sfin) :
      Within wire c (k+1) (.inlet c p) s fin sfin

theorem first_exit_substitution [DecidableEq Cell] (wire : Wire Cell Terminal) (w : LocalGraph)
    (links : Cell → Nat → Pos Cell Terminal) (c : Cell)
    (hw : ∀ i o, wire c i o = compile w links c i o)
    (fuel p e : Nat) (s : Store Cell) (final : Bank)
    (run : execute w fuel p (s c) = some (e,final)) :
    e ≥ 3332 ∧ ∃ k ≤ fuel, (k = 0 → p ≥ 3332) ∧
      Within wire c k (resolve links c p) s (links c e) (replace s c final) := by
  induction fuel generalizing p s with
  | zero =>
    by_cases h : p < 3332
    · simp [execute, Nat.not_le.mpr h] at run
    · have hp : p ≥ 3332 := Nat.le_of_not_gt h
      simp [execute,hp] at run
      obtain ⟨rfl,rfl⟩ := run
      have hs : replace s c (s c) = s := by
        funext d
        by_cases hd : d = c <;> simp [replace,hd]
      exact ⟨hp,0,Nat.le_refl 0,fun _ => hp,by rw [hs]; simpa [resolve,h] using
        (Within.nil (wire := wire) (c := c) (links c p) s)⟩
  | succ fuel ih =>
    by_cases h : p < 3332
    · let a := advance w p (s c)
      let s' := replace s c a.2
      have rr : execute w fuel a.1 (s' c) = some (e,final) := by
        simpa [execute, Nat.not_le.mpr h, s', a] using run
      obtain ⟨he,k,hk,_,rest⟩ := ih a.1 s' rr
      rw [show replace s' c final = replace s c final from replace_twice s c a.2 final] at rest
      have move : step wire (.inlet c p) s = some (resolve links c a.1,s') :=
        embedded_step wire w links c hw p s
      exact ⟨he,k+1,Nat.succ_le_succ hk,by omega,by simpa [resolve,h] using Within.more h move rest⟩
    · have hp : p ≥ 3332 := Nat.le_of_not_gt h
      have base : execute w 0 p (s c) = some (e,final) := by
        simpa [execute,hp] using run
      simp [execute,hp] at base
      obtain ⟨rfl,rfl⟩ := base
      have hs : replace s c (s c) = s := by
        funext d
        by_cases hd : d = c <;> simp [replace,hd]
      exact ⟨hp,0,Nat.zero_le _,fun _ => hp,by rw [hs]; simpa [resolve,h] using
        (Within.nil (wire := wire) (c := c) (links c p) s)⟩

#print axioms embedded_step
#print axioms first_exit_substitution
end FixedNeighbor

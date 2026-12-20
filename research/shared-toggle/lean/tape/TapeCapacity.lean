import Std

namespace UMCFormal.TapeCapacity

inductive Dir where | left | right
def move (i : Nat) : Dir → Nat
  | .left => i - 1
  | .right => i + 1

structure Config (Q A : Type) where
  control : Q
  head : Nat
  read : Nat → A

structure Board (Q A : Type) (n : Nat) where
  control : Q
  head : Fin n
  cells : Fin n → A

abbrev Table (Q A : Type) := Q → A → Option (Q × A × Dir)

def project (c : Config Q A) (hn : c.head < n) : Board Q A n :=
  ⟨c.control, ⟨c.head, hn⟩, fun i => c.read i⟩

def write (c : Config Q A) (p : Q × A × Dir) : Config Q A :=
  ⟨p.1, move c.head p.2.2, fun i => if i = c.head then p.2.1 else c.read i⟩

inductive Event (Q A : Type) (n : Nat) where
  | halt
  | overflow
  | advance (b : Board Q A n)

/-- On a boundary crossing the board reports overflow without committing a write. -/
def step (t : Table Q A) (b : Board Q A n) : Event Q A n :=
  match t b.control (b.cells b.head) with
  | none => .halt
  | some p =>
    if h : move b.head p.2.2 < n then
      .advance ⟨p.1, ⟨move b.head p.2.2,h⟩,
        fun i => if i.val = b.head.val then p.2.1 else b.cells i⟩
    else .overflow

theorem halt_projects (t : Table Q A) (c : Config Q A) (hn : c.head < n)
    (h : t c.control (c.read c.head) = none) :
    step t (project c hn) = .halt := by simp [step, project, h]

theorem advance_projects (t : Table Q A) (c : Config Q A) (hn : c.head < n)
    (p : Q × A × Dir) (h : t c.control (c.read c.head) = some p)
    (hn' : (write c p).head < n) :
    step t (project c hn) = .advance (project (write c p) hn') := by
  have hm : move c.head p.2.2 < n := hn'
  simp [step, project, write, h, hm]

theorem overflow_projects (t : Table Q A) (c : Config Q A) (hn : c.head < n)
    (p : Q × A × Dir) (h : t c.control (c.read c.head) = some p)
    (hn' : ¬ (write c p).head < n) :
    step t (project c hn) = .overflow := by
  have hm : ¬ move c.head p.2.2 < n := hn'
  simp [step, project, h, hm]

/-- Each recorded transition is a real application of the supplied table. -/
inductive Prefix (t : Table Q A) : Config Q A → List (Config Q A) → Prop
  | nil (c) : Prefix t c []
  | cons {c p tail} : t c.control (c.read c.head) = some p →
      Prefix t (write c p) tail → Prefix t c (write c p :: tail)

/-- The first board and every successor run in the same finite cell array. -/
inductive Replay (t : Table Q A) (n : Nat) : Config Q A → List (Config Q A) → Prop
  | nil {c} : c.head < n → Replay t n c []
  | cons {c c' tail} (h : c.head < n) (h' : c'.head < n) :
      step t (project c h) = .advance (project c' h') →
      Replay t n c' tail → Replay t n c (c' :: tail)

/-- Every legal finite prefix fits all sufficiently large boards, not just one. -/
theorem prefix_fits (t : Table Q A) {c : Config Q A} {tail : List (Config Q A)}
    (run : Prefix t c tail) : ∃ k, ∀ n, k ≤ n → Replay t n c tail := by
  induction run with
  | nil c =>
    exact ⟨c.head + 1, fun n h => .nil (by omega)⟩
  | @cons c p tail move tailRun ih =>
    obtain ⟨k, fit⟩ := ih
    refine ⟨max (c.head + 1) (max ((write c p).head + 1) k), ?_⟩
    intro n hn
    have h₀ : c.head < n := by omega
    have h₁ : (write c p).head < n := by omega
    exact .cons h₀ h₁ (advance_projects t c h₀ p move h₁)
      (fit n (by omega))

#print axioms advance_projects
#print axioms prefix_fits

end UMCFormal.TapeCapacity

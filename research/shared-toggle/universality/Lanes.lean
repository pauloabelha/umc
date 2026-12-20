import Full
import Direct

/-!
# A second route to the switch: carry the lane across the rocker

At a fork the rocker chooses a side and flips, regardless of the
approach. The ball's transverse position on that side can still say
which approach it took. The passive divider sees only that position
and the side on which it sits. It never sees the incoming port.

The result concerns ideal tracks. In an implementation the two classes
of arrival must be separable on *each* side, every rocker visit must
alternate, and the fixed outgoing tracks must deliver another admissible
entry. No dimensions, collision law or commercial part are assumed here.
-/

open FixedNeighbor FixedNeighbor.SignedReplay
namespace Lanes

inductive Lane where
  | far   -- branch on the old bit
  | near  -- two paths lead to a common exit
  deriving DecidableEq

/-- X describes a physical observation at the divider, e.g. a lateral band.
    Each side has its own fixed divider. True means the common track. -/
structure Layout (X : Type) where
  land : Bool → Lane → X
  through : Bool → X → Bool

variable {X : Type}

def Sorts (g : Layout X) : Prop :=
  ∀ b, g.through b (g.land b .near) = true ∧ g.through b (g.land b .far) = false

/-- With deterministic observations, exactly one distinction must survive
    on either side. This characterizes an abstract classifier, not the
    geometry needed for a particular passive piece. -/
theorem separation [DecidableEq X] (land : Bool → Lane → X) :
    (∃ d, Sorts ⟨land, d⟩) ↔ ∀ b, land b .near ≠ land b .far := by
  constructor
  · rintro ⟨d,h⟩ b eq
    obtain ⟨near,far⟩ := h b
    dsimp only at near far
    rw [eq, far] at near
    cases near
  · intro h
    exact ⟨fun b x => decide (land b .near = x), fun b => by simp [h b]⟩

/-- The simplest witness is a straight pair of lanes on either arm. -/
def parallel : Layout Lane :=
  ⟨fun _ l => l, fun _ l => decide (l = .near)⟩

theorem parallel_sorts : Sorts parallel := fun _ => ⟨rfl,rfl⟩

/-- The side is the old rocker position. At the divider the inlet number
    has gone. At the outlet even the transverse coordinate has gone. -/
inductive Point (C T X : Type) where
  | port (p : Pos C T)
  | divider (cell : C) (site : Nat) (side : Bool) (x : X)
  | outlet (cell : C) (site exit : Nat)

variable {C T : Type} [DecidableEq C]

def approach (p : Nat) : Lane := if p % 2 == 1 then .near else .far

/-- The two through tracks merge. The other two tracks stay separate. -/
def channel (g : Layout X) (side : Bool) (x : X) : Nat :=
  if g.through side x then 2 else if side then 1 else 0

/-- One move uses one part. Only the rocker touches a stored bit. -/
def move (g : Layout X) (w : Wire C T) :
    Point C T X → Store C → Option (Point C T X × Store C)
  | .port (.terminal _), _ => none
  | .port (.inlet c p), s =>
    let i := p / 2
    let b := (s c).read 1024 i
    some (.divider c i b (g.land b (approach p)), replace s c ((s c).put 1024 i (!b)))
  | .divider c i b x, s => some (.outlet c i (channel g b x), s)
  | .outlet c i e, s => some (.port (w c i e), s)

/-- Exact elapsed moves. Attempting to continue past a sink gives none. -/
def travel (g : Layout X) (w : Wire C T) :
    Nat → Point C T X → Store C → Option (Point C T X × Store C)
  | 0, p, s => some (p,s)
  | k+1, p, s => (move g w p s).bind fun z => travel g w k z.1 z.2

variable {g : Layout X} {w : Wire C T}

/-- The three moves amount to a primitive step followed by any suffix. -/
theorem three (ok : Sorts g) (w : Wire C T) (p : Pos C T) (s : Store C) (k : Nat) :
    travel g w (k+3) (.port p) s =
      (step w p s).bind fun z => travel g w k (.port z.1) z.2 := by
  cases p with
  | terminal _ => rfl
  | inlet c p =>
    have rule (b : Bool) :
        channel g b (g.land b (approach p)) =
        if p % 2 == 1 then 2 else if b then 1 else 0 := by
      unfold approach channel
      split <;> simp [(ok b).1, (ok b).2]
    simp only [travel, move, Option.bind_some, step, outlet, changed, rule]

/-- Factor any run after n complete passages, even when the suffix ends
    between parts. This supplies both simulation and reflection. -/
theorem factor (ok : Sorts g) (n k : Nat) (p : Pos C T) (s : Store C)
    (z : Point C T X) (t : Store C) :
    travel g w (3*n+k) (.port p) s = some (z,t) ↔
      ∃ q u, Steps w n p s q u ∧ travel g w k (.port q) u = some (z,t) := by
  induction n generalizing p s with
  | zero =>
    rw [Nat.mul_zero, Nat.zero_add]
    constructor
    · exact fun h => ⟨_,_,.nil _ _,h⟩
    · rintro ⟨_,_,path,h⟩
      cases path
      exact h
  | succ n ih =>
    rw [show 3*(n+1)+k = (3*n+k)+3 by omega, three ok]
    constructor
    · cases e : step w p s with
      | none => intro h; cases h
      | some a =>
        intro h
        obtain ⟨q,u,path,last⟩ := (ih a.1 a.2).mp h
        exact ⟨q,u,.more e path,last⟩
    · rintro ⟨q,u,path,last⟩
      cases path with
      | more first tail =>
        rw [first]
        exact (ih _ _).mpr ⟨q,u,tail,last⟩

/-- Every observed return to a port, including a halt, occurs at a
    multiple of three. The complete store at that instant agrees. -/
theorem boundary (ok : Sorts g) (k : Nat) (p q : Pos C T) (s t : Store C) :
    travel g w k (.port p) s = some (.port q,t) ↔
      ∃ n, k = 3*n ∧ Steps w n p s q t := by
  constructor
  · intro h
    have splitK := Nat.div_add_mod k 3
    rw [← splitK] at h
    obtain ⟨v,u,path,tail⟩ := (factor ok _ _ _ _ _ _).mp h
    have rem : k % 3 = 0 ∨ k % 3 = 1 ∨ k % 3 = 2 := by omega
    rcases rem with e | e | e
    · rw [e, travel] at tail
      cases tail
      exact ⟨_,by omega,path⟩
    · rw [e] at tail
      cases v <;> cases tail
    · rw [e] at tail
      cases v <;> cases tail
  · rintro ⟨n,rfl,path⟩
    exact (factor ok n 0 _ _ _ _).mpr ⟨_,_,path,rfl⟩

private theorem shorten {k m : Nat} {p q : Point C T X} {s t : Store C}
    (h : travel g w k p s = some (q,t)) (le : m ≤ k) :
    ∃ z u, travel g w m p s = some (z,u) := by
  induction k generalizing m p s with
  | zero =>
    have zero := Nat.eq_zero_of_le_zero le
    exact ⟨q,t,zero.symm ▸ h⟩
  | succ k ih =>
    cases m with
    | zero => exact ⟨_,_,rfl⟩
    | succ m =>
      rw [travel] at h ⊢
      cases e : move g w p s with
      | none => rw [e] at h; cases h
      | some a =>
        rw [e] at h
        exact ih (p := a.1) (s := a.2) h (Nat.le_of_succ_le_succ le)

/-- Divergence agrees even when observation is allowed between parts. -/
theorem unbounded (ok : Sorts g) (w : Wire C T) (p : Pos C T) (s : Store C) :
    (∀ k, ∃ z t, travel g w k (.port p) s = some (z,t)) ↔
    (∀ n, ∃ q t, Steps w n p s q t) := by
  constructor
  · intro live n
    obtain ⟨z,t,h⟩ := live (3*n + 0)
    obtain ⟨q,u,path,_⟩ := (factor ok n 0 _ _ _ _).mp h
    exact ⟨q,u,path⟩
  · intro live k
    obtain ⟨q,t,path⟩ := live k
    exact shorten ((boundary ok (3*k) _ _ _ _).mpr ⟨k,rfl,path⟩) (by omega)

/-- The final observation may inspect the entire store. There is no
    alignment assumption on the instant of arrival. -/
theorem observe (ok : Sorts g) (w : Wire C T) (p q : Pos C T) (s : Store C)
    (P : Store C → Prop) :
    (∃ k t, travel g w k (.port p) s = some (.port q,t) ∧ P t) ↔
    (∃ n t, Steps w n p s q t ∧ P t) := by
  constructor
  · rintro ⟨k,t,h,read⟩
    obtain ⟨n,_,path⟩ := (boundary ok k _ _ _ _).mp h
    exact ⟨n,t,path,read⟩
  · rintro ⟨n,t,path,read⟩
    exact ⟨3*n,t,(boundary ok _ _ _ _ _).mpr ⟨n,rfl,path⟩,read⟩

/-- A fixed wire graph, one launch, and a direct reading of the final banks. -/
def Line (g : Layout X) (a : Start) (y : Tape) : Prop :=
  ∃ k t, travel g lineWire k (.port (.inlet 0 13)) (lineStore a.config.tape) =
    some (.port (.terminal .halt),t) ∧ lineRead t = y

/-- A finite board keeps the two overflows distinct from the halt sink. -/
def Board (g : Layout X) (a : Start) (lo hi : Int) (y : Tape) : Prop :=
  lo ≤ a.lo ∧ a.hi ≤ hi ∧
  ∃ fit : Fits lo hi a.config, ∃ k t,
    travel g (signedWire lo hi) k (.port (actualInlet a.config fit))
      (initStore (load a.image)) = some (.port (.terminal .halt),t) ∧ readTape t = y

theorem board_iff (ok : Sorts g) (a : Start) (lo hi : Int) (y : Tape) :
    Board g a lo hi y ↔ BoardResult a lo hi y := by
  unfold Board BoardResult
  refine and_congr_right fun _ => and_congr_right fun _ => exists_congr fun _ => ?_
  exact observe ok _ _ _ _ (fun t => readTape t = y)

theorem extend (ok : Sorts g) {a : Start} {l h lo hi : Int} {y : Tape}
    (run : Board g a l h y) (left : lo ≤ l) (right : h ≤ hi) :
    Board g a lo hi y :=
  (board_iff ok _ _ _ _).mpr (((board_iff ok _ _ _ _).mp run).extend left right)

open Seven
variable {n : Nat} (M : Cocke.Machine n) {t : Cocke.Ordinary.Config n} {r : Nat}

/-- One ideal two-lane line interprets all finite tables. On halting inputs
    the output is the state and the entire tape relative to the final head.
    The concrete layout `parallel` satisfies the only local sorting condition. -/
theorem universal (ok : Sorts g) (b : Cocke.Ordinary.Bounded t r) :
    let a := loadMachine M t r
    (stops M t ↔ ∃ y, Line g a y) ∧
    (∀ f, result M t f ↔ ∃ y, Line g a y ∧ Decodes y (report f)) ∧
    (¬ stops M t ↔ ∀ k, ∃ z s, travel g lineWire k (.port (.inlet 0 13))
      (lineStore a.config.tape) = some (z,s)) := by
  obtain ⟨start,halt,output,live⟩ := Seven.universal M b
  have same (y : Tape) :
      Line g (loadMachine M t r) y ↔ UnboundedResult (loadMachine M t r).config y := by
    unfold Line UnboundedResult
    rw [start]
    exact observe ok _ _ _ _ (fun t => lineRead t = y)
  simp only [same, unbounded ok]
  exact ⟨halt,output,live⟩

/-- A finite interval suffices for every terminating calculation. The
    decoder uses the same observation window as the fixed construction. -/
theorem finite_universal (ok : Sorts g) (b : Cocke.Ordinary.Bounded t r)
    (f : Cocke.Config n) :
    result M t f ↔ ∃ lo hi y, Board g (loadMachine M t r) lo hi y ∧
      readUniversal (sample y (hi.toNat + 1)) = some (report f) := by
  simp only [board_iff ok]
  exact Seven.finite_universal M b f

/-- The same translation also works when the program chooses the wiring.
    This route recovers the absolute head and has no support restriction. -/
theorem direct (ok : Sorts g) (c f : Cocke.Ordinary.Config n) :
    (∃ j, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
      ∃ k s, travel g (Direct.board M) k (.port (Direct.inlet c)) (Direct.memory c.tape) =
        some (.port (Direct.sink f),s) ∧ Direct.inspect s = f.tape := by
  rw [Direct.universal]
  exact (observe ok _ _ _ _ (fun s => Direct.inspect s = f.tape)).symm

#print axioms separation
#print axioms parallel_sorts
#print axioms three
#print axioms factor
#print axioms boundary
#print axioms unbounded
#print axioms observe
#print axioms board_iff
#print axioms extend
#print axioms universal
#print axioms finite_universal
#print axioms direct

end Lanes

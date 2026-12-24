import LocalObservation

/-!
Branchless read/set circuits and a criterion for their short-call simulations.
A public tick completes at the sole exit. The Boolean component of its result
records whether it passed the public goal inlet on the way. The goal inlet
itself always exits unchanged. Only that intermediate boundary is public.
-/
namespace PriorArt.ShortCalls
open Network

inductive Op (I : Type)
  | read (i : I)
  | write (i : I) (b : Bool)
  deriving DecidableEq

inductive Dest (I : Type)
  | dead
  | goal
  | jump (a : Op I)

structure Program (I : Type) where
  branch : I → Bool → Dest I
  afterWrite : I → Bool → Dest I

variable {I S A : Type}

namespace Program
variable (g : Program I) [DecidableEq I]
def next (m : I → Bool) : Op I → Dest I
  | .read i => g.branch i (m i)
  | .write i b => g.afterWrite i b

def memory (m : I → Bool) : Op I → (I → Bool)
  | .read _ => m
  | .write i b => update m i b

inductive Wins : (I → Bool) → Dest I → Prop
  | goal (m) : Wins m .goal
  | step {m a} : Wins (memory m a) (g.next m a) → Wins m (.jump a)
end Program

structure Pulse (S A : Type) where
  tick : S → A → S × Bool

namespace Pulse
variable (G : Pulse S A)
def calls : Calls S (Option A) where
  finish s p := match p with
    | none => s
    | some a => (G.tick s a).1
  stop s p q t := ∃ a, p = some a ∧ q = none ∧ (G.tick s a).2 = true ∧ t = (G.tick s a).1

abbrev Safe (s : S) := G.calls.Safe (fun _ => false) s

def result (s : S) (a : A) :=
  if (G.tick s a).2 then none else some (G.tick s a).1

/-- A budget counts scheduler choices, not individual site visits.
The successful goal observation is represented by none. -/
def Hits : Nat → Option S → Prop
  | _, none => True
  | 0, some _ => False
  | n+1, some s => ∃ a, Hits n (G.result s a)

theorem hits_more (n : Nat) (s : Option S) : G.Hits n s → G.Hits (n+1) s := by
  induction n generalizing s with
  | zero => cases s <;> simp [Hits]
  | succ n ih =>
    cases s with
    | none => exact id
    | some s =>
      rintro ⟨a,h⟩
      exact ⟨a,ih _ h⟩

theorem safe_no_hit {s : S} (ok : G.Safe s) (n : Nat) : ¬G.Hits n (some s) := by
  induction n generalizing s with
  | zero => exact id
  | succ n ih =>
    rintro ⟨a,h⟩
    unfold result at h
    cases flag : (G.tick s a).2 with
    | true =>
      have fail := (G.calls.safe_iff _ _).mp ok s (some a) none (G.tick s a).1
        .start ⟨a,rfl,rfl,flag,rfl⟩ (by simp)
      cases fail
    | false =>
      have ok' : G.Safe (G.tick s a).1 := G.calls.safe_reach _ ok (.call .start (some a))
      exact ih ok' (by simpa [flag] using h)

theorem safe_iff (s : S) : G.Safe s ↔ ∀ n, ¬G.Hits n (some s) := by
  constructor
  · exact fun ok => G.safe_no_hit ok
  · intro no
    apply (G.calls.safe_iff _ _).mpr
    rintro t p q u r ⟨a,rfl,rfl,flag,rfl⟩ _
    have h : ∀ n, ¬G.Hits n (some t) := by
      clear flag
      induction r with
      | start => exact no
      | @call t r p ih =>
        cases p with
        | none => exact ih
        | some b =>
          intro n hit
          apply ih (n+1)
          refine ⟨b,?_⟩
          unfold result
          split
          · simp [Hits]
          · exact hit
      | pause _ _ st _ =>
        obtain ⟨b,rfl,eq,_⟩ := st
        cases eq
    exact (h 1 ⟨a,by simp [result,flag,Hits]⟩).elim

def Inert (s : S) := ∀ a, G.result s a = some s

theorem inert_no_hit {s : S} (d : G.Inert s) (n) : ¬G.Hits n (some s) := by
  induction n with
  | zero => exact id
  | succ n ih =>
    rintro ⟨a,h⟩
    rw [d a] at h
    exact ih h

/-- A single effective tick, permitting stutters and guesses which halt
permanently without signalling. -/
structure Forced (s : S) (y : Option S) : Prop where
  progress : ∃ a, G.result s a = y
  only : ∀ a, G.result s a = y ∨ G.result s a = some s ∨
    ∃ d, G.result s a = some d ∧ G.Inert d

theorem forced_hit {s : S} {y : Option S} (f : G.Forced s y) (n : Nat) :
    G.Hits (n+1) (some s) → G.Hits n y := by
  induction n with
  | zero =>
    rintro ⟨a,h⟩
    rcases f.only a with eq | eq | ⟨d,eq,stop⟩
    · exact eq ▸ h
    · rw [eq] at h; cases h
    · rw [eq] at h; exact (G.inert_no_hit stop _ h).elim
  | succ n ih =>
    rintro ⟨a,h⟩
    rcases f.only a with eq | eq | ⟨d,eq,stop⟩
    · exact eq ▸ h
    · rw [eq] at h; exact G.hits_more _ _ (ih h)
    · rw [eq] at h; exact (G.inert_no_hit stop _ h).elim

inductive Chain : S → Option S → Prop
  | last {s y} : G.Forced s y → Chain s y
  | cons {s t y} : G.Forced s (some t) → Chain t y → Chain s y

theorem shrink {s y} (chain : G.Chain s y) (n : Nat) :
    G.Hits (n+1) (some s) → G.Hits n y := by
  induction chain with
  | last f => exact G.forced_hit f _
  | cons f _ ih => exact fun h => ih (G.hits_more _ _ (G.forced_hit f _ h))

theorem expand {s y} (chain : G.Chain s y) (h : ∃ n, G.Hits n y) :
    ∃ n, G.Hits n (some s) := by
  induction chain with
  | last f =>
    obtain ⟨a,e⟩ := f.progress
    obtain ⟨n,h⟩ := h
    exact ⟨n+1,a,by rw [e]; exact h⟩
  | cons f _ ih =>
    obtain ⟨a,e⟩ := f.progress
    obtain ⟨n,h⟩ := ih h
    exact ⟨n+1,a,by rw [e]; exact h⟩

section Simulation
variable (g : Program I) [DecidableEq I]
variable (ready : (I → Bool) → Op I → S) (idle : (I → Bool) → S)

def encode (m : I → Bool) : Dest I → Option S
  | .goal => none
  | .dead => some (idle m)
  | .jump a => some (ready m a)

structure Simulates : Prop where
  halt : ∀ m, G.Inert (idle m)
  route : ∀ m a, G.Chain (ready m a) (encode ready idle (Program.memory m a) (g.next m a))

theorem sim_hits (sim : G.Simulates g ready idle) (m : I → Bool) (d : Dest I) :
    (∃ n, G.Hits n (encode ready idle m d)) ↔ g.Wins m d := by
  constructor
  · rintro ⟨n,h⟩
    induction n generalizing m d with
    | zero =>
      cases d with
      | goal => exact .goal _
      | dead => cases h
      | jump a => cases h
    | succ n ih =>
      cases d with
      | goal => exact .goal _
      | dead => exact (G.inert_no_hit (sim.halt m) _ h).elim
      | jump a => exact .step (ih _ _ (G.shrink (sim.route m a) n h))
  · intro win
    induction win with
    | goal => exact ⟨0,trivial⟩
    | @step m a _ ih => exact G.expand (sim.route m a) ih

theorem simulation_safe_iff (sim : G.Simulates g ready idle) (m : I → Bool) (a : Op I) :
    G.Safe (ready m a) ↔ ¬g.Wins m (.jump a) := by
  rw [G.safe_iff, ← G.sim_hits g ready idle sim]
  simp [encode]
end Simulation
end Pulse
end PriorArt.ShortCalls

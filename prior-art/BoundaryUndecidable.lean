import BoundaryAlternator

/-!
# The diagonal obstruction, with concrete finite binary transition tables

A program is an arbitrary finite two-symbol, one-tape Turing machine
with a designated start state. Input is a finite right-hand tape image
packed as in Cocke.Config. The head starts on a blank with blank left
tape. A decision machine answers by the bit under its head at halt.

Fix *any* assignment of finite images to programs. Ask the decision
machine on the image of p whether the alternator for p, started on that
same image, permits only strict histories. This is a diagonal subproblem.
The proof does not assume a universal interpreter or a prior theorem
that the halting set is undecidable. It applies in particular to
effective self-delimiting program codes. Reductions from other input
conventions require the usual effective recoding.
-/
namespace PriorArt.BoundaryUndecidable

open BoundaryAlternator

structure Program where
  width : Nat
  start : Fin width
  machine : Cocke.Machine width

def launch (p : Program) (v : Nat) : Cocke.Config p.width := ⟨p.start,false,0,v⟩

def Stops (p : Program) (v : Nat) : Prop :=
  Halts (machineStep p.machine) (launch p v)

/-- The recognizer property quantifies over concrete finite binary tables. -/
def Recognizes (code : Program → Nat) (test : Program → Nat → Prop) (D : Program) :=
  ∀ p, Stops D (code p) ↔ test p (code p)

/-- Deciding the property requires a finite halting run on every promised input.
    A halt over a one answers yes. -/
def Decides (code : Program → Nat) (test : Program → Nat → Prop) (D : Program) :=
  ∀ p, ∃ k f, Common.run (machineStep D.machine) k (launch D (code p)) = some f ∧
    machineStep D.machine f = none ∧ (f.read = true ↔ test p (code p))

/-- A run of machineStep is precisely the native trace of the repository's
    two-way binary machine. -/
theorem run_trace {n : Nat} (M : Cocke.Machine n) (k : Nat) (x y : Cocke.Config n) :
    Common.run (machineStep M) k x = some y ↔ Cocke.Trace M k x y := by
  induction k generalizing x with
  | zero =>
    constructor
    · intro h; cases Option.some.inj h; exact .nil _
    · intro h; cases h; rfl
  | succ k ih =>
    constructor
    · intro h
      cases e : M x.state x.read with
      | none => simp [Common.run,machineStep,e] at h
      | some a =>
        exact .more e ((ih _).mp (by simpa [Common.run,machineStep,e] using h))
    · intro h
      cases h with
      | more e tail =>
        simpa only [Common.run,machineStep,e,Option.map_some,Option.bind_some] using
          (ih _).mpr tail

/-- Turn a Boolean decider into a recognizer by diverting a negative
    halt to a fresh sink state. The added state continually moves right. -/
def sink {n : Nat} : Cocke.Action (n+1) := ⟨false,false,0⟩

def augment {n : Nat} (M : Cocke.Machine n) : Cocke.Machine (n+1) :=
  Fin.cases (fun _ => some sink) (fun q b =>
    match M q b with
    | some a => some ⟨a.write,a.left,a.next.succ⟩
    | none => if b then none else some sink)

def recognize (p : Program) : Program := ⟨p.width+1,p.start.succ,augment p.machine⟩

variable {n : Nat} (M : Cocke.Machine n)

def lift (c : Cocke.Config n) : Cocke.Config (n+1) :=
  ⟨c.state.succ,c.read,c.left,c.right⟩

theorem step_lift {c d : Cocke.Config n} (h : machineStep M c = some d) :
    machineStep (augment M) (lift c) = some (lift d) := by
  cases e : M c.state c.read with
  | none => simp [machineStep,e] at h
  | some a =>
    have hd : Cocke.move c a = d := by simpa [machineStep,e] using h
    subst d
    simp only [machineStep,lift,augment,Fin.cases_succ,e,Option.map_some,Cocke.move]
    cases a.left <;> rfl

theorem run_lift {k : Nat} {c d : Cocke.Config n}
    (h : Common.run (machineStep M) k c = some d) :
    Common.run (machineStep (augment M)) k (lift c) = some (lift d) := by
  induction k generalizing c with
  | zero => cases Option.some.inj h; rfl
  | succ k ih =>
    cases e : machineStep M c with
    | none => simp [Common.run,e] at h
    | some x =>
      rw [Common.run,step_lift M e]
      exact ih (by simpa [Common.run,e] using h)

theorem sink_total {c : Cocke.Config (n+1)} (h : c.state=0) (k : Nat) :
    ∃ f, Common.run (machineStep (augment M)) k c = some f := by
  induction k generalizing c with
  | zero => exact ⟨c,rfl⟩
  | succ k ih =>
    have st : machineStep (augment M) c = some (Cocke.move c sink) := by
      simp [machineStep,h,augment]
    rw [Common.run,st]
    exact ih (c := Cocke.move c sink) rfl

theorem lifted_halt {c : Cocke.Config n} (last : machineStep M c = none) :
    Halts (machineStep (augment M)) (lift c) ↔ c.read = true := by
  have missing : M c.state c.read = none := by simpa [machineStep] using last
  cases bit : c.read with
  | true =>
    exact iff_of_true ⟨0,lift c,rfl,by simp [machineStep,lift,augment,bit,bit ▸ missing]⟩ rfl
  | false =>
    have st : machineStep (augment M) (lift c) = some (Cocke.move (lift c) sink) := by
      rw [bit] at missing
      simp [machineStep,lift,augment,bit,missing]
    refine iff_of_false ?_ (by decide)
    rintro ⟨k,y,run,last'⟩
    obtain ⟨z,live⟩ := sink_total M (c := Cocke.move (lift c) sink) rfl k
    have succ : Common.run (machineStep (augment M)) (k+1) (lift c) = some z := by
      rw [Common.run,st]; exact live
    rw [Common.run_append,run] at succ
    simp [Common.run,last'] at succ

theorem halts_suffix {C : Type} (F : C → Option C) {c d : C} {k : Nat}
    (h : Common.run F k c = some d) : Halts F c ↔ Halts F d := by
  constructor
  · rintro ⟨i,t,atI,last⟩
    have le : k ≤ i := by
      by_cases le : k ≤ i
      · exact le
      rw [show k=i+((k-i-1)+1) by omega,Common.run_append,atI] at h
      simp [Common.run,last] at h
    rw [show i=k+(i-k) by omega,Common.run_append,h] at atI
    exact ⟨i-k,t,atI,last⟩
  · rintro ⟨i,t,atI,last⟩
    exact ⟨k+i,t,by rw [Common.run_append,h]; exact atI,last⟩

theorem recognizes_of_decides {code : Program → Nat} {test : Program → Nat → Prop}
    {D : Program} (ok : Decides code test D) :
    Recognizes code test (recognize D) := by
  intro p
  obtain ⟨_,_,run,last,reply⟩ := ok p
  exact (halts_suffix _ (run_lift D.machine run)).trans ((lifted_halt D.machine last).trans reply)

variable (code : Program → Nat) (test : Program → Nat → Prop)

/-- No program halts exactly on the diagonal nonhalting instances. -/
theorem no_recognizer (correct : ∀ p v, test p v ↔ ¬ Stops p v) :
    ¬ ∃ D, Recognizes code test D := by
  rintro ⟨D,ok⟩
  exact iff_not_self ((ok D).trans (correct D _))

theorem no_decider (correct : ∀ p v, test p v ↔ ¬ Stops p v) :
    ¬ ∃ D, Decides code test D := by
  rintro ⟨D,ok⟩
  exact no_recognizer code test correct ⟨recognize D,recognizes_of_decides ok⟩

/-- The physical interface tested here is the empty mask of the
    one-site abstract alternator. -/
def SafeInstance (p : Program) (v : Nat) : Prop :=
  Agreement (machineStep p.machine) (launch p v) (fun _ => (launch p v,false))

theorem safe_iff_nonhalting (p : Program) (v : Nat) :
    SafeInstance p v ↔ ¬ Stops p v := quotient_iff_not_halts _ _ _

theorem no_safety_recognizer : ¬ ∃ D, Recognizes code SafeInstance D :=
  no_recognizer code _ safe_iff_nonhalting

theorem no_safety_decider : ¬ ∃ D, Decides code SafeInstance D :=
  no_decider code _ safe_iff_nonhalting

#print axioms run_trace
#print axioms no_safety_recognizer
#print axioms no_safety_decider
end PriorArt.BoundaryUndecidable

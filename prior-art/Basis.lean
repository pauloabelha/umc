import Std
import Common
import Network

/-!
# Shared structural proof generators

The common ideal carriers of information are a retained Boolean and a
transient route. A primitive visit flips exactly one retained bit; its
outlet may expose the old bit or discard it. Here we prove an explicit
mutual refinement between the two-mouth Bickford double switch and the
Ani/UMC switch-line basis. This is not a minimality theorem.
-/
namespace PriorArt.Basis

open Common

inductive Mouth where | a | b
  deriving DecidableEq, Repr

inductive SLPort where | switch | line
  deriving DecidableEq, Repr

inductive SLExit where | branch (old : Bool) | line
  deriving DecidableEq, Repr

/-- One UMC/Ani switch-line visit. -/
def slVisit (b : Bool) : SLPort → SLExit × Bool
  | .switch => (.branch b, !b)
  | .line => (.line, !b)

/-- The two branching mouths of Bickford's double switch share a bit. -/
def doubleVisit (b : Bool) (m : Mouth) : (Mouth × Bool) × Bool :=
  ((m,b), !b)

/-- A merge of the two outputs on the second mouth, leaving the first
    mouth's outputs disjoint, realizes the switch-line interface. -/
def mergedDouble (b : Bool) : SLPort → SLExit × Bool
  | .switch => let ((_, old), after) := doubleVisit b .a
               (.branch old, after)
  | .line => let (_, after) := doubleVisit b .b
             (.line, after)

theorem double_to_sl (b : Bool) (p : SLPort) :
    mergedDouble b p = slVisit b p := by
  cases p <;> rfl

/-- Figure 15: two separate switch-line sites, wired so either public
    input visits its line, flips that bit, then visits the other site's
    branching mouth. The two actual bits must agree at ready boundaries. -/
inductive Position where
  | inlet (m : Mouth)
  | internal (m : Mouth)
  | outlet (m : Mouth) (old : Bool)
  deriving DecidableEq, Repr

structure PairState where
  pos : Position
  a : Bool
  b : Bool
  deriving DecidableEq, Repr

def pairStep : Step PairState
  | ⟨.inlet .a, a, b⟩ => some ⟨.internal .a, (slVisit a .line).2, b⟩
  | ⟨.inlet .b, a, b⟩ => some ⟨.internal .b, a, (slVisit b .line).2⟩
  | ⟨.internal .a, a, b⟩ =>
      some ⟨.outlet .a b, a, (slVisit b .switch).2⟩
  | ⟨.internal .b, a, b⟩ =>
      some ⟨.outlet .b a, (slVisit a .switch).2, b⟩
  | ⟨.outlet _ _, _, _⟩ => none

def pairReady (s : PairState) : Prop :=
  match s.pos with
  | .internal _ => False
  | _ => s.a = s.b

theorem sl_to_double (m : Mouth) (bit : Bool) :
    FirstExit pairStep pairReady ⟨.inlet m, bit, bit⟩
      ⟨.outlet m (doubleVisit bit m).1.2,
        (doubleVisit bit m).2, (doubleVisit bit m).2⟩ 2 := by
  constructor
  · decide
  · cases m <;> cases bit <;> rfl
  · rfl
  · intro i pos lt
    have hi : i = 1 := by omega
    subst i
    cases m <;> cases bit <;> exact ⟨_, rfl, by simp [pairReady]⟩

/-- Breaking the intermediate connection cannot silently complete the
    second bit update. -/
def cutPairStep : Step PairState
  | ⟨.internal _, _, _⟩ => none
  | s => pairStep s

theorem cut_pair (m : Mouth) (b : Bool) :
    run cutPairStep 2 ⟨.inlet m, b,b⟩ = none := by
  cases m <;> cases b <;> rfl

/-- The same two-site construction in the generic wiring algebra. -/
def slComponent : Network.Component Bool SLPort SLExit :=
  ⟨fun p b => some (slVisit b p)⟩

def other : Mouth → Mouth
  | .a => .b
  | .b => .a

def pairCircuit : Network.Circuit Mouth SLPort SLExit (Mouth × Bool) Bool :=
  ⟨fun _ => slComponent, fun site output =>
    match output with
    | .line => .inlet (other site) .switch
    | .branch old => .exit (other site,old)⟩

def encodePair (s : PairState) : Network.Config Mouth SLPort (Mouth × Bool) Bool :=
  ⟨match s.pos with
    | .inlet m => .inlet m .line
    | .internal m => .inlet (other m) .switch
    | .outlet m old => .exit (m,old),
   fun m => match m with | .a => s.a | .b => s.b⟩

/-- Site-level wiring of the generic algebra agrees with the original
    explicit two-bit state machine, including terminal steps. -/
theorem pair_network_step (s : PairState) :
    Network.advance pairCircuit (encodePair s) = (pairStep s).map encodePair := by
  rcases s with ⟨p, a, b⟩
  cases p with
  | inlet m => cases m <;> cases a <;> cases b <;>
      simp [Network.advance, pairCircuit, encodePair, pairStep, slComponent,
        slVisit, other] <;> funext x <;> cases x <;> rfl
  | internal m => cases m <;> cases a <;> cases b <;>
      simp [Network.advance, pairCircuit, encodePair, pairStep, slComponent,
        slVisit, other] <;> funext x <;> cases x <;> rfl
  | outlet m old => rfl

#print axioms pair_network_step
#print axioms double_to_sl
#print axioms sl_to_double
#print axioms cut_pair
end PriorArt.Basis

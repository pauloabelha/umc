import OneBarrel
import SorterNecessity

/-! Exact local transition bridge between the native OneBarrel proof
and the relational model used for the sorter lower bound. -/
namespace MarbleRoom.SorterCorrespondence
open MarbleRoom.SorterNecessity

def place (material : Bool) : MarbleRelay.OneBarrel.Place → Place
  | .barrel => .barrel
  | .sorter => .sorter 0
  | .phase => .lever (if material then 2 else 1)
  | .mouth => .lever 0
  | .arm b => .sorter (if b then 2 else 1)
  | .out n => .out n

def store (s : MarbleRelay.OneBarrel.Room) : Nat → Bool
  | 0 => s.bit
  | 1 => s.cPhase
  | 2 => s.hPhase
  | _ => false

def encode (s : MarbleRelay.OneBarrel.Room) : Room :=
  ⟨place false s.control, place true s.helper, store s⟩

def moveControl (n : Network) (s : Room) : Option Room :=
  match s.control with
  | .lever i => some {s with control := n.leverOut i (s.bits i), bits := SorterNecessity.flip s.bits i}
  | .sorter i => some {s with control := n.sorterOut i false}
  | _ => none

def moveHelper (n : Network) (s : Room) : Option Room :=
  match s.helper with
  | .lever i => some {s with helper := n.leverOut i (s.bits i), bits := SorterNecessity.flip s.bits i}
  | .sorter i => some {s with helper := n.sorterOut i true}
  | _ => none

/-- When both balls are resident in B only the joint release is enabled.
Otherwise either available local move is allowed; no step after either exit. -/
def options (n : Network) (s : Room) : List Room :=
  match s.control, s.helper with
  | .out _, _ | _, .out _ => []
  | .barrel, .barrel => [{s with control := n.discharge, helper := n.discharge}]
  | _, _ => (moveControl n s).toList ++ (moveHelper n s).toList

theorem step_options {n : Network} {s t : Room} : Step n s t ↔ t ∈ options n s := by
  constructor
  · intro h
    cases h with
    | blind e =>
      cases e with
      | tip bits => simp [options]
      | control i p bits active =>
        cases p <;> simp_all [options, live, moveControl, moveHelper]
      | helper p i bits active =>
        cases p <;> simp_all [options, live, moveControl, moveHelper]
    | sortControl i p bits active =>
      cases p <;> simp_all [options, live, moveControl, moveHelper]
    | sortHelper p i bits active =>
      cases p <;> simp_all [options, live, moveControl, moveHelper]
  · intro h
    obtain ⟨c,p,bits⟩ := s
    cases c <;> cases p <;>
      simp [options, moveControl, moveHelper] at h
    all_goals first
      | (subst t; exact .blind (.tip bits))
      | (subst t; exact .blind (.control _ _ _ True.intro))
      | (subst t; exact .blind (.helper _ _ _ True.intro))
      | (subst t; exact .sortControl _ _ _ True.intro)
      | (subst t; exact .sortHelper _ _ _ True.intro)
      | (rcases h with e | e <;> subst t <;>
          first | exact .blind (.control _ _ _ True.intro)
                | exact .blind (.helper _ _ _ True.intro)
                | exact .sortControl _ _ _ True.intro
                | exact .sortHelper _ _ _ True.intro)

theorem flip_data (s : MarbleRelay.OneBarrel.Room) : SorterNecessity.flip (store s) 0 = store {s with bit := !s.bit} := by
  funext i
  match i with
  | 0 | 1 | 2 | i+3 => simp [SorterNecessity.flip, store]

theorem flip_control (s : MarbleRelay.OneBarrel.Room) : SorterNecessity.flip (store s) 1 = store {s with cPhase := !s.cPhase} := by
  funext i
  match i with
  | 0 | 1 | 2 | i+3 => simp [SorterNecessity.flip, store]

theorem flip_helper (s : MarbleRelay.OneBarrel.Room) : SorterNecessity.flip (store s) 2 = store {s with hPhase := !s.hPhase} := by
  funext i
  match i with
  | 0 | 1 | 2 | i+3 => simp [SorterNecessity.flip, store]

theorem control_corresponds (s : MarbleRelay.OneBarrel.Room) :
    moveControl incumbent (encode s) = (MarbleRelay.OneBarrel.moveC s).map encode := by
  obtain ⟨c,h,b,p,q⟩ := s
  cases c with
  | barrel => rfl
  | sorter => rfl
  | phase => cases p <;> simp [moveControl, encode, place, incumbent, MarbleRelay.OneBarrel.moveC, MarbleRelay.OneBarrel.route, MarbleRelay.lever, MarbleRelay.flip, store] <;> funext i <;> (match i with | 0 | 1 | 2 | i+3 => simp [SorterNecessity.flip, store])
  | mouth => cases b <;> simp [moveControl, encode, place, incumbent, MarbleRelay.OneBarrel.moveC, MarbleRelay.OneBarrel.route, MarbleRelay.lever, MarbleRelay.flip, store] <;> funext i <;> (match i with | 0 | 1 | 2 | i+3 => simp [SorterNecessity.flip, store])
  | arm side => cases side <;> rfl
  | out n => rfl

theorem helper_corresponds (s : MarbleRelay.OneBarrel.Room) :
    moveHelper incumbent (encode s) = (MarbleRelay.OneBarrel.moveH s).map encode := by
  obtain ⟨c,h,b,p,q⟩ := s
  cases h with
  | barrel => rfl
  | sorter => rfl
  | phase => cases q <;> simp [moveHelper, encode, place, incumbent, MarbleRelay.OneBarrel.moveH, MarbleRelay.OneBarrel.route, MarbleRelay.lever, MarbleRelay.flip, store] <;> funext i <;> (match i with | 0 | 1 | 2 | i+3 => simp [SorterNecessity.flip, store])
  | mouth => cases b <;> simp [moveHelper, encode, place, incumbent, MarbleRelay.OneBarrel.moveH, MarbleRelay.OneBarrel.route, MarbleRelay.lever, MarbleRelay.flip, store] <;> funext i <;> (match i with | 0 | 1 | 2 | i+3 => simp [SorterNecessity.flip, store])
  | arm side => cases side <;> rfl
  | out n => rfl

def nativeOptions (s : MarbleRelay.OneBarrel.Room) : List MarbleRelay.OneBarrel.Room :=
  match s.control, s.helper with
  | .out _, _ | _, .out _ => []
  | .barrel, .barrel => [{s with control := .sorter, helper := .sorter}]
  | _, _ => (MarbleRelay.OneBarrel.moveC s).toList ++ (MarbleRelay.OneBarrel.moveH s).toList


theorem options_normal {n : Network} {s : Room}
    (c : live s.control) (h : live s.helper)
    (notBoth : ¬ (s.control = .barrel ∧ s.helper = .barrel)) :
    options n s = (moveControl n s).toList ++ (moveHelper n s).toList := by
  obtain ⟨p,q,bits⟩ := s
  cases p <;> cases q <;> simp_all [live, options]

theorem native_options_normal {s : MarbleRelay.OneBarrel.Room}
    (c : live (place false s.control)) (h : live (place true s.helper))
    (notBoth : ¬ (s.control = .barrel ∧ s.helper = .barrel)) :
    nativeOptions s = (MarbleRelay.OneBarrel.moveC s).toList ++
      (MarbleRelay.OneBarrel.moveH s).toList := by
  obtain ⟨p,q,b,cP,hP⟩ := s
  cases p <;> cases q <;> simp_all [live, place, nativeOptions]

theorem place_barrel (m : Bool) (p : MarbleRelay.OneBarrel.Place) :
    place m p = .barrel ↔ p = .barrel := by
  cases p <;> simp [place]

/-- Map the two available contacts (joint release is one contact) exactly,
including terminal states and all three retained bits. -/
theorem options_corresponds (s : MarbleRelay.OneBarrel.Room) :
    options incumbent (encode s) = (nativeOptions s).map encode := by
  classical
  by_cases c : live (place false s.control)
  · by_cases h : live (place true s.helper)
    · by_cases both : s.control = .barrel ∧ s.helper = .barrel
      · obtain ⟨p,q,b,pb,qb⟩ := s
        obtain ⟨ep,eq⟩ := both
        simp only at ep eq
        subst p
        subst q
        rfl
      · have nb : ¬ ((encode s).control = .barrel ∧ (encode s).helper = .barrel) := by
          simpa [encode, place_barrel] using both
        rw [options_normal c h nb, native_options_normal c h both,
            control_corresponds, helper_corresponds]
        cases MarbleRelay.OneBarrel.moveC s <;> cases MarbleRelay.OneBarrel.moveH s <;> rfl
    · obtain ⟨p,q,b,pb,qb⟩ := s
      cases q <;> simp_all [place, live, options, encode, nativeOptions]
      cases p <;> rfl
  · obtain ⟨p,q,b,pb,qb⟩ := s
    cases p <;> simp_all [place, live, options, encode, nativeOptions]

/-- Respect the native first-exit boundary; raw tick by itself does not
stop on terminal positions. -/
def nativeStep (s t : MarbleRelay.OneBarrel.Room) : Prop :=
  live (place false s.control) ∧ live (place true s.helper) ∧
    ∃ priority : Bool, MarbleRelay.OneBarrel.tick s priority = some t

theorem tick_normal {s : MarbleRelay.OneBarrel.Room}
    (h : ¬ (s.control = .barrel ∧ s.helper = .barrel)) (priority : Bool) :
    MarbleRelay.OneBarrel.tick s priority =
      if priority then (MarbleRelay.OneBarrel.moveH s).or (MarbleRelay.OneBarrel.moveC s)
      else (MarbleRelay.OneBarrel.moveC s).or (MarbleRelay.OneBarrel.moveH s) := by
  obtain ⟨p,q,b,cP,hP⟩ := s
  cases p <;> cases q <;> simp_all [MarbleRelay.OneBarrel.tick]

theorem native_options_iff {s t : MarbleRelay.OneBarrel.Room} :
    t ∈ nativeOptions s ↔ nativeStep s t := by
  classical
  by_cases c : live (place false s.control)
  · by_cases h : live (place true s.helper)
    · by_cases both : s.control = .barrel ∧ s.helper = .barrel
      · obtain ⟨p,q,b,pb,qb⟩ := s
        obtain ⟨ep,eq⟩ := both
        simp only at ep eq
        subst p
        subst q
        simp [nativeOptions, nativeStep, place, live, MarbleRelay.OneBarrel.tick, eq_comm]
      · rw [native_options_normal c h both]
        unfold nativeStep
        simp only [c,h,true_and,tick_normal both]
        cases e : MarbleRelay.OneBarrel.moveC s <;>
          cases d : MarbleRelay.OneBarrel.moveH s <;>
          simp [Option.or, eq_comm]
        all_goals first
          | (constructor <;> intro x
             · rcases x with x | x
               · exact ⟨false, by simp [x]⟩
               · exact ⟨true, by simp [x]⟩
             · obtain ⟨a,ha⟩ := x
               cases a <;> simp_all)
          | (constructor <;> intro x
             · exact ⟨false, by simp [x]⟩
             · obtain ⟨a,ha⟩ := x
               cases a <;> simp_all)
    · obtain ⟨p,q,b,pb,qb⟩ := s
      cases q <;> simp_all [place, live, nativeOptions, nativeStep]
      cases p <;> simp
  · obtain ⟨p,q,b,pb,qb⟩ := s
    cases p <;> simp_all [place, live, nativeOptions, nativeStep]

/-- The relational model has exactly the original two-priority successors,
with no extra phases, observational state, or invented return events. -/
theorem step_iff_native {s : MarbleRelay.OneBarrel.Room} {u : Room} :
    Step incumbent (encode s) u ↔ ∃ t, nativeStep s t ∧ encode t = u := by
  rw [step_options, options_corresponds, List.mem_map]
  exact exists_congr (fun t => and_congr native_options_iff Iff.rfl)

/-- A finite guarded native execution and its encoding have precisely
the same reachable states. No finiteness bound is needed. -/
theorem reach_encode {start : MarbleRelay.OneBarrel.Room} {u : Room} :
    Reach (Step incumbent) (encode start) u ↔
      ∃ t, Reach nativeStep start t ∧ encode t = u := by
  constructor
  · intro path
    induction path with
    | refl => exact ⟨start, .refl, rfl⟩
    | next _ event ih =>
      obtain ⟨s, r, eq⟩ := ih
      rw [← eq] at event
      obtain ⟨t, next, same⟩ := step_iff_native.mp event
      exact ⟨t, .next r next, same⟩
  · rintro ⟨t,r,rfl⟩
    induction r with
    | refl => exact .refl
    | next _ event ih => exact .next ih (step_iff_native.mpr ⟨_, event, rfl⟩)

theorem place_injective (material : Bool) {p q : MarbleRelay.OneBarrel.Place}
    (eq : place material p = place material q) : p = q := by
  cases material <;> cases p <;> cases q <;> simp_all [place]
  all_goals first
    | split at eq <;> simp_all
    | split at eq <;> split at eq <;> simp_all

theorem encode_injective {s t : MarbleRelay.OneBarrel.Room}
    (eq : encode s = encode t) : s = t := by
  have c : s.control = t.control := place_injective false (congrArg Room.control eq)
  have h : s.helper = t.helper := place_injective true (congrArg Room.helper eq)
  have b : s.bit = t.bit := congrArg (fun u : Room => u.bits 0) eq
  have p : s.cPhase = t.cPhase := congrArg (fun u : Room => u.bits 1) eq
  have q : s.hPhase = t.hPhase := congrArg (fun u : Room => u.bits 2) eq
  cases s
  cases t
  simp_all

theorem reach_iff_native {s t : MarbleRelay.OneBarrel.Room} :
    Reach (Step incumbent) (encode s) (encode t) ↔ Reach nativeStep s t := by
  constructor
  · intro r
    obtain ⟨u, ru, eq⟩ := reach_encode.mp r
    exact encode_injective eq ▸ ru
  · intro r
    exact reach_encode.mpr ⟨t, r, rfl⟩

#print axioms step_iff_native
#print axioms reach_encode
#print axioms reach_iff_native
end MarbleRoom.SorterCorrespondence

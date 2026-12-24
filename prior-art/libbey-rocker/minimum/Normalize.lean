import Routes
namespace Libbey.LowerBound

def flipState (s m : Nat) : Nat := s ^^^ m
def flipPort (p m : Nat) : Nat := p ^^^ ((m / 2^(p/2)) % 2)
def flipOutlet (o m : Nat) : Nat := o ^^^ (3*((m / 2^(o/4)) % 2))
def flipDestination (ports p m : Nat) : Nat :=
  if p < ports then flipPort p m else p
def flipWire (ports : Nat) (w : Wire) (m : Nat) : Wire :=
  fun o => flipDestination ports (w (flipOutlet o m)) m

-- Case bounds are tiny, but all possible local states and labels are included.
private theorem cases4 (n : Nat) (h : n < 4) :
    n=0 ∨ n=1 ∨ n=2 ∨ n=3 := by omega
private theorem cases8 (n : Nat) (h : n < 8) :
    n=0 ∨ n=1 ∨ n=2 ∨ n=3 ∨ n=4 ∨ n=5 ∨ n=6 ∨ n=7 := by omega

theorem flipState_bound (ports s m : Nat) (hp : ports = 2 ∨ ports = 4)
    (hs : s < 2^(ports/2)) (hm : m < 2^(ports/2)) :
    flipState s m < 2^(ports/2) := by
  rcases hp with rfl | rfl
  · have ss : s = 0 ∨ s = 1 := by omega
    have mm : m = 0 ∨ m = 1 := by omega
    rcases ss with rfl | rfl <;> rcases mm with rfl | rfl <;> decide
  · rcases cases4 s hs with rfl | rfl | rfl | rfl <;>
    rcases cases4 m hm with rfl | rfl | rfl | rfl <;> decide

theorem flipState_self (m : Nat) : flipState m m = 0 := by simp [flipState]

theorem flipState_ne_zero {s m : Nat} (hne : s ≠ m) : flipState s m ≠ 0 := by
  intro h
  have e := congrArg (fun x => x ^^^ m) h
  simp [flipState, Nat.xor_assoc] at e
  exact hne e

theorem flipPort_bound (ports p m : Nat) (hp : ports = 2 ∨ ports = 4)
    (hi : p < ports) (hm : m < 2^(ports/2)) :
    flipPort p m < ports := by
  rcases hp with rfl | rfl
  · have pp : p = 0 ∨ p = 1 := by omega
    have mm : m = 0 ∨ m = 1 := by omega
    rcases pp with rfl | rfl <;> rcases mm with rfl | rfl <;> decide
  · rcases cases4 p hi with rfl | rfl | rfl | rfl <;>
    rcases cases4 m hm with rfl | rfl | rfl | rfl <;> decide

theorem flipPort_invol (p m : Nat) (hp : p < 4) (hm : m < 4) :
    flipPort (flipPort p m) m = p := by
  rcases cases4 p hp with rfl | rfl | rfl | rfl <;>
  rcases cases4 m hm with rfl | rfl | rfl | rfl <;> decide

theorem flipOutlet_invol (o m : Nat) (ho : o < 8) (hm : m < 4) :
    flipOutlet (flipOutlet o m) m = o := by
  rcases cases8 o ho with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
  rcases cases4 m hm with rfl | rfl | rfl | rfl <;> decide

theorem contact_outlet_bound (p s : Nat) (hp : p < 4) (hs : s < 4) :
    (contact p s).1 < 8 := by
  rcases cases4 p hp with rfl | rfl | rfl | rfl <;>
  rcases cases4 s hs with rfl | rfl | rfl | rfl <;> decide

theorem contact_flip (p s m : Nat) (hp : p < 4) (hs : s < 4) (hm : m < 4) :
    contact (flipPort p m) (flipState s m) =
      (flipOutlet (contact p s).1 m, flipState (contact p s).2 m) := by
  rcases cases4 p hp with rfl | rfl | rfl | rfl <;>
  rcases cases4 s hs with rfl | rfl | rfl | rfl <;>
  rcases cases4 m hm with rfl | rfl | rfl | rfl <;> decide

theorem flipDestination_bound {ports p m : Nat} (hp : ports = 2 ∨ ports = 4)
    (pd : p < ports+3) (hm : m < 2^(ports/2)) :
    flipDestination ports p m < ports+3 := by
  by_cases h : p < ports
  · have b := flipPort_bound ports p m hp h hm
    simpa [flipDestination,h] using (by omega : flipPort p m < ports+3)
  · simpa [flipDestination,h] using pd

theorem flipWire_bound {ports : Nat} {w : Wire} {m : Nat}
    (hp : ports = 2 ∨ ports = 4) (hw : ∀ o, w o < ports+3)
    (hm : m < 2^(ports/2)) : ∀ o, flipWire ports w m o < ports+3 := by
  intro o
  exact flipDestination_bound hp (hw _) hm

theorem Route.flip {ports w p s path out final} (r : Route ports w p s path out final)
    (hp : ports = 2 ∨ ports = 4) (hs : s < 2^(ports/2)) (hm : m < 2^(ports/2)) :
    Route ports (flipWire ports w m) (flipDestination ports p m) (flipState s m)
      (path.map fun x => (flipPort x.1 m,flipState x.2 m)) out (flipState final m) := by
  have maxp : ports ≤ 4 := by omega
  have maxs : 2^(ports/2) ≤ 4 := by rcases hp with rfl | rfl <;> decide
  induction r with
  | @stop p s ht =>
    simpa [flipDestination,Nat.not_lt.mpr ht] using
      (Route.stop (w:=flipWire ports w m) (s:=flipState s m) ht)
  | @visit p s path out final hi rest ih =>
    have b := flipPort_bound ports p m hp hi hm
    have st := contact_flip p s m (by omega) (by omega) (by omega)
    have inv := flipOutlet_invol (contact p s).1 m (contact_outlet_bound p s (by omega) (by omega)) (by omega)
    simp only [flipDestination,if_pos hi,List.map_cons]
    apply Route.visit b
    rw [st]
    change Route ports (flipWire ports w m)
      (flipDestination ports (w (flipOutlet (flipOutlet (contact p s).1 m) m)) m)
      (flipState (contact p s).2 m) _ _ _
    rw [inv]
    exact ih (contact_small ports p s hp hi hs)

def flipCall (m : Nat) (c : Call) : Call :=
    ⟨flipPort c.inlet m,flipState c.before m,c.outlet,flipState c.after m⟩

theorem Realizes.flip {ports w cs} (rs : Realizes ports w cs)
    (hp : ports = 2 ∨ ports = 4) (hm : m < 2^(ports/2))
    (starts : ∀ c ∈ cs, c.inlet < ports ∧ c.before < 2^(ports/2)) :
    Realizes ports (flipWire ports w m) (cs.map (flipCall m)) := by
  induction rs with
  | nil => exact .nil
  | @cons c cs path r rs ih =>
    have h := starts c (by simp)
    apply Realizes.cons
    · have rt := r.flip hp h.2 hm
      simpa [flipCall,flipDestination,h.1] using rt
    · apply ih
      intro d hd
      exact starts d (by simp [hd])

def callsFrom (ports sense toggle ready0 ready1 : Nat) : List Call :=
  [⟨sense,ready0,ports,ready1⟩, ⟨sense,ready1,ports+1,ready0⟩,
   ⟨toggle,ready0,ports+2,ready1⟩, ⟨toggle,ready1,ports+2,ready0⟩]

theorem callsFrom_flip (ports sense toggle ready0 ready1 : Nat) :
    (callsFrom ports sense toggle ready0 ready1).map (flipCall ready0) =
      calls ports (flipPort sense ready0) (flipPort toggle ready0) (flipState ready1 ready0) := by
  simp [callsFrom, calls, flipCall, flipState_self]

/-- Every exact two-ready-state realization normalizes to zero without
changing its external terminal labels or introducing a component. -/
theorem normalize {ports sense toggle ready0 ready1 : Nat} {w : Wire}
    (hp : ports = 2 ∨ ports = 4) (hw : ∀ o, w o < ports+3)
    (hs : sense < ports) (ht : toggle < ports) (hst : sense ≠ toggle)
    (h0 : ready0 < 2^(ports/2)) (h1 : ready1 < 2^(ports/2)) (h01 : ready0 ≠ ready1)
    (rs : Realizes ports w (callsFrom ports sense toggle ready0 ready1)) :
    ∃ w' s t a, (∀ o, w' o < ports+3) ∧ s < ports ∧ t < ports ∧ s ≠ t ∧
      0 < a ∧ a < 2^(ports/2) ∧ Realizes ports w' (calls ports s t a) := by
  have maxp : ports ≤ 4 := by omega
  have maxs : 2^(ports/2) ≤ 4 := by rcases hp with rfl | rfl <;> decide
  have distinct : flipPort sense ready0 ≠ flipPort toggle ready0 := by
    intro eq
    have e := congrArg (fun p => flipPort p ready0) eq
    change flipPort (flipPort sense ready0) ready0 = flipPort (flipPort toggle ready0) ready0 at e
    rw [flipPort_invol sense ready0 (by omega) (by omega),flipPort_invol toggle ready0 (by omega) (by omega)] at e
    exact hst e
  have positive : 0 < flipState ready1 ready0 := Nat.pos_of_ne_zero (flipState_ne_zero h01.symm)
  refine ⟨flipWire ports w ready0,flipPort sense ready0,flipPort toggle ready0,flipState ready1 ready0,
    flipWire_bound hp hw h0,flipPort_bound ports sense ready0 hp hs h0,
    flipPort_bound ports toggle ready0 hp ht h0,distinct,positive,flipState_bound ports ready1 ready0 hp h1 h0,?_⟩
  have a := rs.flip hp h0 (by intro c hc; simp [callsFrom] at hc; rcases hc with rfl | rfl | rfl | rfl <;> simp [hs,ht,h0,h1])
  rw [callsFrom_flip] at a
  exact a

theorem no_one_rocker {sense toggle ready0 ready1 : Nat} {w : Wire}
    (hw : ∀ o, w o < 5) (hs : sense < 2) (ht : toggle < 2) (hst : sense ≠ toggle)
    (h0 : ready0 < 2) (h1 : ready1 < 2) (h01 : ready0 ≠ ready1) :
    ¬ Realizes 2 w (callsFrom 2 sense toggle ready0 ready1) := by
  intro rs
  obtain ⟨w',s,t,a,hw',hs',ht',hst',pos,ha,rs'⟩ :=
    normalize (Or.inl rfl) hw hs ht hst h0 h1 h01 rs
  have aeq : a = 1 := by omega
  subst a
  exact no_one_rocker_normalized s t hs' ht' hst' w' hw' rs'

#print axioms Route.flip
#print axioms normalize
#print axioms no_one_rocker
end Libbey.LowerBound

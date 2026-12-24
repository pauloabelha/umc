import Normalize
namespace Libbey.LowerBound

def swapState (s : Nat) : Nat := (s%2)*2+s/2
def swapPort (p : Nat) : Nat := p ^^^ 2
def swapOutlet (o : Nat) : Nat := o ^^^ 4
def swapDestination (p : Nat) : Nat := if p < 4 then swapPort p else p
def swapWire (w : Wire) : Wire := fun o => swapDestination (w (swapOutlet o))

theorem swapState_bound {s : Nat} (h : s < 4) : swapState s < 4 := by
  have c : s=0 ∨ s=1 ∨ s=2 ∨ s=3 := by omega
  rcases c with rfl|rfl|rfl|rfl <;> decide

theorem swapPort_bound {p : Nat} (h : p < 4) : swapPort p < 4 := by
  have c : p=0 ∨ p=1 ∨ p=2 ∨ p=3 := by omega
  rcases c with rfl|rfl|rfl|rfl <;> decide

theorem swapOutlet_invol (o : Nat) : swapOutlet (swapOutlet o) = o := by
  simp [swapOutlet,Nat.xor_assoc]

theorem swapContact {p s : Nat} (hp : p < 4) (hs : s < 4) :
    contact (swapPort p) (swapState s) =
      (swapOutlet (contact p s).1,swapState (contact p s).2) := by
  have pp : p=0 ∨ p=1 ∨ p=2 ∨ p=3 := by omega
  have ss : s=0 ∨ s=1 ∨ s=2 ∨ s=3 := by omega
  rcases pp with rfl|rfl|rfl|rfl <;> rcases ss with rfl|rfl|rfl|rfl <;> decide

theorem swapWire_bound {w : Wire} (hw : ∀ o, w o < 7) :
    ∀ o, swapWire w o < 7 := by
  intro o
  have h := hw (swapOutlet o)
  by_cases hi : w (swapOutlet o) < 4
  · simp only [swapWire,swapDestination,if_pos hi]
    have b := swapPort_bound hi
    omega
  · simpa [swapWire,swapDestination,hi] using h

theorem Route.swap {w p s path out final} (r : Route 4 w p s path out final)
    (hs : s < 4) :
    Route 4 (swapWire w) (swapDestination p) (swapState s)
      (path.map fun x => (swapPort x.1,swapState x.2)) out (swapState final) := by
  induction r with
  | @stop p s ht =>
    simpa [swapDestination,Nat.not_lt.mpr ht] using
      (Route.stop (w:=swapWire w) (s:=swapState s) ht)
  | @visit p s path out final hi rest ih =>
    simp only [swapDestination,if_pos hi,List.map_cons]
    apply Route.visit (swapPort_bound hi)
    rw [swapContact hi hs]
    change Route 4 (swapWire w) (swapDestination (w (swapOutlet (swapOutlet (contact p s).1)))) _ _ _ _
    rw [swapOutlet_invol]
    exact ih (contact_small 4 p s (Or.inr rfl) hi hs)

def swapCall (c : Call) : Call :=
  ⟨swapPort c.inlet,swapState c.before,c.outlet,swapState c.after⟩

theorem Realizes.swap {w cs} (r : Realizes 4 w cs)
    (starts : ∀ c ∈ cs, c.before < 4 ∧ c.inlet < 4) :
    Realizes 4 (swapWire w) (cs.map swapCall) := by
  induction r with
  | nil => exact .nil
  | @cons c cs path r rs ih =>
    have h := starts c (by simp)
    apply Realizes.cons
    · simpa [swapCall,swapDestination,h.2] using r.swap h.1
    · exact ih (fun d hd => starts d (by simp [hd]))

theorem swap_calls {w s t a} (r : Realizes 4 w (calls 4 s t a))
    (hs : s < 4) (ht : t < 4) (ha : a < 4) :
    Realizes 4 (swapWire w) (calls 4 (swapPort s) (swapPort t) (swapState a)) := by
  have h := r.swap (by intro c hc; simp [calls] at hc; rcases hc with rfl|rfl|rfl|rfl <;> simp [hs,ht,ha])
  simpa [calls,swapCall,swapState] using h

/-- The inverse encoding just exchanges terminal names 4 and 5. -/
def invertExit (p : Nat) : Nat := if p = 4 then 5 else if p = 5 then 4 else p
def invertWire (w : Wire) : Wire := fun o => invertExit (w o)

theorem invertExit_internal {p : Nat} (h : p < 4) : invertExit p = p := by
  simp [invertExit,show p ≠ 4 by omega,show p ≠ 5 by omega]

theorem invertExit_terminal {p : Nat} (h : 4 ≤ p) : 4 ≤ invertExit p := by
  simp only [invertExit]; split <;> (try omega); split <;> omega

theorem invertWire_bound {w : Wire} (hw : ∀ o, w o < 7) :
    ∀ o, invertWire w o < 7 := by
  intro o
  have h := hw o
  simp only [invertWire,invertExit]; split <;> (try omega); split <;> omega

theorem Route.invert {w p s path out final} (r : Route 4 w p s path out final) :
    Route 4 (invertWire w) (invertExit p) s path (invertExit out) final := by
  induction r with
  | @stop p s ht => exact Route.stop (invertExit_terminal ht)
  | @visit p s path out final hi rest ih =>
    rw [invertExit_internal hi]
    exact Route.visit hi ih

def invertCall (c : Call) : Call :=
  ⟨c.inlet,c.before,invertExit c.outlet,c.after⟩

theorem Realizes.invert {w cs} (r : Realizes 4 w cs)
    (starts : ∀ c ∈ cs, c.inlet < 4) :
    Realizes 4 (invertWire w) (cs.map invertCall) := by
  induction r with
  | nil => exact .nil
  | @cons c cs path r rs ih =>
    have h := starts c (by simp)
    apply Realizes.cons
    · simpa [invertCall,invertExit_internal h] using r.invert
    · exact ih (fun d hd => starts d (by simp [hd]))

theorem Realizes.each {ports w cs} (r : Realizes ports w cs) :
    ∀ c ∈ cs, ∃ path, Route ports w c.inlet c.before path c.outlet c.after := by
  induction r with
  | nil => simp
  | @cons c cs path r rs ih =>
    intro d hd
    rcases List.mem_cons.mp hd with rfl|hd
    · exact ⟨path,r⟩
    · exact ih d hd

theorem Realizes.of_each {ports w cs}
    (h : ∀ c ∈ cs, ∃ path, Route ports w c.inlet c.before path c.outlet c.after) :
    Realizes ports w cs := by
  induction cs with
  | nil => exact .nil
  | cons c cs ih =>
    obtain ⟨path,r⟩ := h c (by simp)
    exact .cons r (ih (fun d hd => h d (by simp [hd])))

/-- Exchange the abstract zero and one names, then normalize the new zero.
This relabels ports and external sense terminals, but changes no component. -/
theorem invert_calls {w s t a} (r : Realizes 4 w (calls 4 s t a))
    (hs : s < 4) (ht : t < 4) (ha : a < 4) :
    Realizes 4 (invertWire (flipWire 4 w a))
      (calls 4 (flipPort s a) (flipPort t a) a) := by
  have f := r.flip (Or.inr rfl) (by simpa using ha)
    (by intro c hc; simp [calls] at hc; rcases hc with rfl|rfl|rfl|rfl <;> simp [hs,ht,ha])
  have h := f.invert (by
    intro c hc
    simp [calls,flipCall,flipState] at hc
    rcases hc with rfl|rfl|rfl|rfl
    all_goals exact flipPort_bound 4 _ a (Or.inr rfl) (by omega) (by simpa using ha))
  apply Realizes.of_each
  intro c hc
  apply h.each c
  simp [calls,flipCall,invertCall,flipState,invertExit] at hc ⊢
  rcases hc with h|h|h|h
  · exact Or.inr (Or.inl h)
  · exact Or.inl h
  · exact Or.inr (Or.inr (Or.inr h))
  · exact Or.inr (Or.inr (Or.inl h))

#print axioms invert_calls
#print axioms swap_calls
end Libbey.LowerBound

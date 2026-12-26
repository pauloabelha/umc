import FullImportInitialization

/-! Project a checked literal traversal onto one retained switch.
Untouched sites are a corollary, not an additional simulator assumption. -/
namespace UMC.Stack.ReceiptFrame
open PriorArt.Certificate PriorArt.HierarchicalReceipt

theorem event_update {c : Circuit} {e : Event} {s t : Config}
    (h : checkEvent c e s = some t) :
    s.state[e.site]? = some e.old ∧
    t.state = s.state.set e.site e.new := by
  have hh := (checkEvent_sound h).1
  rcases s with ⟨p,bits⟩
  cases p with
  | exit p => simp [eventStep] at hh
  | inlet i p =>
    simp only [eventStep] at hh
    cases hs : c.sites[i]? with
    | none => simp [hs] at hh
    | some site =>
      cases hb : bits[i]? with
      | none => simp [hs,hb] at hh
      | some old =>
        cases hr : site.component.rows.find? (fun r => r.inlet == p && r.old == old) with
        | none => simp [hs,hb,hr] at hh
        | some row =>
          cases hw : site.wires[row.outlet]? with
          | none => simp [hs,hb,hr,hw] at hh
          | some next =>
            simp [hs,hb,hr,hw] at hh
            obtain ⟨rfl,rfl⟩ := hh
            exact ⟨hb,rfl⟩

/-- Last local write, or the original bit if the site was not visited.
The optional value preserves the distinction between absent and zero. -/
def project (i : Nat) : List Event → Option Nat → Option Nat
  | [], b => b
  | e :: es, b => project i es (if e.site = i then some e.new else b)

theorem replay_project {c : Circuit} {es : List Event} {s t : Config}
    (h : replay c es s = some t) (i : Nat) :
    t.state[i]? = project i es s.state[i]? := by
  induction es generalizing s with
  | nil =>
    simp [replay] at h
    subst t
    rfl
  | cons e es ih =>
    simp only [replay] at h
    cases he : checkEvent c e s with
    | none => simp [he] at h
    | some u =>
      have tail : replay c es u = some t := by simpa [he] using h
      rw [ih tail, (event_update he).2]
      simp only [project,List.getElem?_set]
      by_cases eq : e.site = i
      · have hb := (List.getElem?_eq_some_iff.mp (event_update he).1).choose
        subst i
        simp [hb]
      · simp [eq]

theorem project_untouched (i : Nat) (es : List Event) (b : Option Nat)
    (h : ∀ e ∈ es, e.site ≠ i) : project i es b = b := by
  induction es generalizing b with
  | nil => rfl
  | cons e es ih =>
    have ne := h e (by simp)
    simp only [project,ne,if_false]
    exact ih b (fun x hx => h x (by simp [hx]))

theorem replay_frame {c : Circuit} {es : List Event} {s t : Config}
    (h : replay c es s = some t) (i : Nat)
    (untouched : ∀ e ∈ es, e.site ≠ i) : t.state[i]? = s.state[i]? :=
  (replay_project h i).trans (project_untouched i es _ untouched)

/-- The projected state can be checked chunk by chunk with no global frame copy. -/
theorem project_append (i : Nat) (l r : List Event) (b : Option Nat) :
    project i (l ++ r) b = project i r (project i l b) := by
  induction l generalizing b with
  | nil => rfl
  | cons a l ih => simp only [List.cons_append,project,ih]

/-- A frame is restored even if touched, provided its local final write
returns it to the original value; no reliance on disjoint call graphs. -/
theorem replay_restores {c : Circuit} {es : List Event} {s t : Config}
    (h : replay c es s = some t) (i : Nat)
    (restored : project i es s.state[i]? = s.state[i]?) :
    t.state[i]? = s.state[i]? :=
  (replay_project h i).trans restored

#print axioms event_update
#print axioms replay_project
#print axioms project_untouched
#print axioms replay_frame
#print axioms project_append
#print axioms replay_restores
end UMC.Stack.ReceiptFrame

import LowerBound
namespace Libbey.LowerBound

/-- Unbounded first-exit semantics: the only possible next contact is
the destination installed on the outlet selected by the old state. -/
inductive Route (ports : Nat) (w : Wire) : Nat → Nat → List (Nat × Nat) → Nat → Nat → Prop
  | stop {p s} (terminal : ports ≤ p) : Route ports w p s [] p s
  | visit {p s path out final} (internal : p < ports)
      (rest : Route ports w (w (contact p s).1) (contact p s).2 path out final) :
      Route ports w p s ((p,s)::path) out final

theorem Route.length_unique {ports w p s path out final path' out' final'}
    (a : Route ports w p s path out final) (b : Route ports w p s path' out' final') :
    path.length = path'.length := by
  induction a generalizing path' out' final' with
  | stop ht =>
    cases b with
    | stop => rfl
    | visit hi _ => omega
  | visit hi rest ih =>
    cases b with
    | stop ht => omega
    | visit hi' rest' => simp [ih rest']

theorem Route.suffix {ports w p s path out final} (r : Route ports w p s path out final)
    (q : Nat × Nat) (h : q ∈ path) :
    ∃ tail, Route ports w q.1 q.2 tail out final ∧ tail.length ≤ path.length := by
  induction r with
  | stop ht => simp at h
  | @visit p s path out final hi rest ih =>
    rcases List.mem_cons.mp h with eq | mem
    · subst q
      exact ⟨_, Route.visit hi rest, Nat.le_refl _⟩
    · obtain ⟨tail,rt,le⟩ := ih mem
      exact ⟨tail,rt,by simp; omega⟩

/-- A deterministic terminating route never revisits the complete internal configuration. -/
theorem Route.nodup {ports w p s path out final} (r : Route ports w p s path out final) :
    path.Nodup := by
  induction r with
  | stop => simp
  | @visit p s path out final hi rest ih =>
    apply List.nodup_cons.mpr
    refine ⟨?_,ih⟩
    intro mem
    obtain ⟨tail,rt,le⟩ := rest.suffix (p,s) mem
    have eq := (Route.visit hi rest).length_unique rt
    simp at eq
    omega

/-- A list of distinct elements included in a finite cover cannot be longer than it. -/
theorem nodup_cover {α : Type} [DecidableEq α] {xs ys : List α}
    (nd : xs.Nodup) (fit : ∀ x ∈ xs, x ∈ ys) : xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => simp
  | cons a xs ih =>
    obtain ⟨notin,nd'⟩ := List.nodup_cons.mp nd
    have ha : a ∈ ys := fit a (by simp)
    have sub : ∀ x ∈ xs, x ∈ ys.erase a := by
      intro x hx
      apply (List.mem_erase_of_ne ?_).mpr
      · exact fit x (by simp [hx])
      · intro eq; subst x; exact notin hx
    have bound := ih nd' sub
    rw [List.length_erase_of_mem ha] at bound
    have pos : 0 < ys.length := by cases ys <;> simp_all
    simp; omega

/-- Numeric bit update preserves the finite state perimeter, for one or two rockers. -/
theorem contact_small (ports p s : Nat) (hp : ports = 2 ∨ ports = 4)
    (hi : p < ports) (hs : s < 2^(ports/2)) :
    (contact p s).2 < 2^(ports/2) := by
  rcases hp with rfl | rfl
  · have pp : p = 0 ∨ p = 1 := by omega
    have ss : s = 0 ∨ s = 1 := by omega
    rcases pp with rfl | rfl <;> rcases ss with rfl | rfl <;> decide
  · have pp : p = 0 ∨ p = 1 ∨ p = 2 ∨ p = 3 := by omega
    have ss : s = 0 ∨ s = 1 ∨ s = 2 ∨ s = 3 := by omega
    rcases pp with rfl | rfl | rfl | rfl <;> rcases ss with rfl | rfl | rfl | rfl <;> decide

def cover (ports : Nat) : List (Nat × Nat) :=
  (List.range ports).flatMap fun p => (List.range (2^(ports/2))).map fun s => (p,s)

theorem cover_length (ports : Nat) (h : ports = 2 ∨ ports = 4) :
    (cover ports).length = ports*(2^(ports/2)) := by
  rcases h with rfl | rfl <;> decide

theorem Route.fit_cover {ports w p s path out final} (r : Route ports w p s path out final)
    (hp : ports = 2 ∨ ports = 4) (hs : s < 2^(ports/2)) :
    ∀ q ∈ path, q ∈ cover ports := by
  induction r with
  | stop => simp
  | @visit p s path out final hi rest ih =>
    intro q hq
    rcases List.mem_cons.mp hq with eq | hq
    · subst q
      simp only [cover,List.mem_flatMap,List.mem_range,List.mem_map]
      exact ⟨p,hi,s,hs,rfl⟩
    · exact ih (contact_small ports p s hp hi hs) q hq

theorem Route.bound {ports w p s path out final} (r : Route ports w p s path out final)
    (hp : ports = 2 ∨ ports = 4) (hs : s < 2^(ports/2)) :
    path.length ≤ ports*(2^(ports/2)) := by
  have le := nodup_cover r.nodup (r.fit_cover hp hs)
  simpa [cover_length ports hp] using le

/-- All specified calls, considered in order, have exact independent
first-exit witnesses of the one installed wiring. -/
inductive Realizes (ports : Nat) (w : Wire) : List Call → Prop
  | nil : Realizes ports w []
  | cons {c cs path} (r : Route ports w c.inlet c.before path c.outlet c.after)
      (rs : Realizes ports w cs) : Realizes ports w (c::cs)

/-- A successful unbounded route drives the bounded full checker whenever
its complete prefix is disjoint from the already visited configurations
and its fuel covers the next call. -/
theorem Route.full_of_route {ports w p s path out final}
    (r : Route ports w p s path out final) (c : Call) (cs : List Call)
    (hout : out = c.outlet) (hfinal : final = c.after)
    (fuel : Nat) (seen : List (Nat × Nat))
    (fresh : ∀ q ∈ path, q ∉ seen)
    (enough : path.length+1 ≤ fuel)
    (tailOk : match cs with
      | [] => True
      | d::_ => full ports w (fuel-(path.length+1)) cs d.inlet d.before [] = true) :
    full ports w fuel (c::cs) p s seen = true := by
  induction r generalizing fuel seen with
  | @stop p s ht =>
    cases fuel with
    | zero => simp at enough
    | succ f =>
      have hn : ¬c.outlet < ports := by omega
      simp only [full,hout,hfinal,if_neg hn,BEq.rfl,Bool.and_self,if_true]
      cases cs with
      | nil => rfl
      | cons d ds => simpa using tailOk
  | @visit p s path out final hi rest ih =>
    cases fuel with
    | zero => simp at enough
    | succ f =>
      have no : (p,s) ∉ seen := fresh _ (by simp)
      have hseen : seen.contains (p,s) = false := by simpa using no
      simp only [full,if_pos hi,hseen,Bool.false_eq_true,if_false]
      apply ih hout hfinal f ((p,s)::seen)
      · intro q hq
        have ne : q ≠ (p,s) := by
          intro eq
          subst q
          exact (List.nodup_cons.mp (Route.visit hi rest).nodup).1 hq
        simp only [List.mem_cons,not_or]
        exact ⟨ne,fresh q (List.mem_cons_of_mem _ hq)⟩
      · simp at enough; omega
      · cases cs with
        | nil => trivial
        | cons d ds =>
          have e : f+1-(((p,s)::path).length+1) = f-(path.length+1) := by simp
          simpa [e] using tailOk

theorem Realizes.checked {ports w cs} (rs : Realizes ports w cs)
    (hp : ports = 2 ∨ ports = 4)
    (starts : ∀ c ∈ cs, c.before < 2^(ports/2))
    (fuel : Nat) (enough : cs.length*(ports*(2^(ports/2))+1) ≤ fuel) :
    match cs with
    | [] => True
    | c::_ => full ports w fuel cs c.inlet c.before [] = true := by
  induction rs generalizing fuel with
  | nil => trivial
  | @cons c cs path r rs ih =>
    change full ports w fuel (c::cs) c.inlet c.before [] = true
    have len := r.bound hp (starts c (by simp))
    have e : path.length+1 ≤ fuel := by simp [Nat.succ_mul] at enough; omega
    apply r.full_of_route c cs rfl rfl fuel [] (by simp) e
    have restStarts : ∀ d ∈ cs, d.before < 2^(ports/2) := by
      intro d hd
      exact starts d (by simp [hd])
    have restFuel : cs.length*(ports*(2^(ports/2))+1) ≤ fuel-(path.length+1) := by
      simp [Nat.succ_mul] at enough
      omega
    cases cs with
    | nil => trivial
    | cons d ds => exact ih restStarts _ restFuel

theorem no_one_rocker_normalized (s t : Nat) (hs : s < 2) (ht : t < 2)
    (hne : s ≠ t) (w : Wire) (hw : ∀ o, w o < 5) :
    ¬ Realizes 2 w (calls 2 s t 1) := by
  intro r
  have ok := r.checked (Or.inl rfl) (by simp [calls]) 20 (by simp [calls])
  change full 2 w 20 (calls 2 s t 1) s 0 [] = true at ok
  rw [one_rocker_normalized s t hs ht hne w hw] at ok
  contradiction

#print axioms no_one_rocker_normalized
end Libbey.LowerBound

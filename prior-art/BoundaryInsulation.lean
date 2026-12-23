import ChungCompatibility

/-!
# Insulated public entrances

On the ordinary quotient of the original tensor, a public location is
not allowed to hide a genuine partial computation merely because its
endpoints are equal. A fresh entrance with no arriving outlet and a
terminal with no departing inlet exclude precisely those possibilities.

The full language theorem includes arbitrary interspersed inert public
loops, including at unused inputs and outputs. Public locations must
have actual original port representatives.
-/
namespace PriorArt.BoundaryInsulation
open Common Network IOLanguage LanguageTensor DirectedQuotient ChungCompatibility

variable {Site I O E C J S : Type}

/-- No primitive outlet leads to a designated public input class. -/
def Insulated (q : Admissible Site I O E C) (entry : J → Site × I) : Prop :=
  ∀ i o j, q.classes.outlet i o ≠ q.classes.inlet (entry j).1 (entry j).2

/-- Expand the strict trace with inert observations at any public port. -/
inductive Decorated : List (Arc (J ⊕ E)) → History J E → Prop where
  | nil : Decorated [] []
  | idle (p : J ⊕ E) (rest : Decorated xs h) : Decorated ((p,p)::xs) h
  | call (i : J) (o : E) (rest : Decorated xs h) :
      Decorated ((.inl i,.inr o)::xs) ((i,o)::h)

def mapArc (f : A → B) (a : Arc A) : Arc B := (f a.1,f a.2)

theorem no_arrival (q : Admissible Site I O E C) (k : C)
    (no : ∀ i o, q.classes.outlet i o ≠ k)
    {a : C} {xs : List (Raw Site I O)}
    (p : Path (classArc q) a xs k) : a = k ∧ erase xs = [] := by
  generalize eq : k = b at p
  induction p with
  | nil a => exact ⟨rfl,rfl⟩
  | cons x tail ih =>
    obtain ⟨dest,empty⟩ := ih eq
    cases x with
    | stutter port => exact ⟨dest,empty⟩
    | visit v => exact (no v.site v.output (dest.trans eq.symm)).elim

theorem no_departure (q : Admissible Site I O E C) (k : C)
    (no : ∀ i p, q.classes.inlet i p ≠ k)
    {b : C} {xs : List (Raw Site I O)}
    (p : Path (classArc q) k xs b) : k = b ∧ erase xs = [] := by
  generalize eq : k = a at p
  induction p with
  | nil a => subst a; exact ⟨rfl,rfl⟩
  | cons x tail ih =>
    cases x with
    | stutter port => exact ih eq
    | visit v => exact (no v.site v.input eq.symm).elim

/-- Each observable block is either a genuine completed call or an
    idle public self-loop whose original visit list is empty. -/
theorem classify_block (q : Admissible Site I O E C) (entry : J → Site × I)
    (exits : PublicExits q) (inject : Function.Injective entry)
    (ins : Insulated q entry) (a b : J ⊕ E) (xs : List (Raw Site I O))
    (p : Path (classArc q) (publicLocation q entry exits a) xs
      (publicLocation q entry exits b)) :
    (a=b ∧ erase xs=[]) ∨
      ∃ i o, a=.inl i ∧ b=.inr o ∧
        ClassRoute q (q.classes.inlet (entry i).1 (entry i).2) (erase xs) o := by
  cases b with
  | inl j =>
    have n := no_arrival q _ (fun i o => ins i o j) p
    exact Or.inl ⟨public_locations_distinct q entry exits inject n.1,n.2⟩
  | inr o =>
    cases a with
    | inl i => exact Or.inr ⟨i,o,rfl,rfl,path_to_route q _ _ _ p o (exits.terminal o)⟩
    | inr r =>
      have n := no_departure q _ (q.terminal_no_inlet _ _ (exits.terminal r)) p
      exact Or.inl ⟨public_locations_distinct q entry exits inject n.1,n.2⟩

theorem decorated_groups_forward (q : Admissible Site I O E C) (entry : J → Site × I)
    (exits : PublicExits q) (inject : Function.Injective entry)
    (ins : Insulated q entry)
    (ys : List (Arc (J ⊕ E))) (raw : List (Raw Site I O))
    (g : Groups (classArc q) raw (ys.map (mapArc (publicLocation q entry exits)))) :
    ∃ h, Decorated ys h ∧ ClassExpands q entry h (erase raw) := by
  induction ys generalizing raw with
  | nil => cases g; exact ⟨[],.nil,.nil⟩
  | cons a ys ih =>
    rcases a with ⟨a,b⟩
    cases g with
    | cons path ne rest =>
      obtain ⟨h,dec,ex⟩ := ih _ rest
      rcases classify_block q entry exits inject ins a b _ path with ⟨rfl,empty⟩|⟨i,o,rfl,rfl,route⟩
      · exact ⟨h,.idle a dec,by simpa [erase_append,empty] using ex⟩
      · exact ⟨(i,o)::h,.call i o dec,by rw [erase_append]; exact .cons i o route ex⟩

/-- Conversely insert an actual original-port stutter for each idle
    public event, and all actual primitive visits for calls. -/
theorem decorated_groups_backward (q : Admissible Site I O E C)
    (entry : J → Site × I) (exits : PublicExits q)
    (rep : ∀ p : J ⊕ E, ∃ port : Port Site I O,
      q.classes.ofPort port = publicLocation q entry exits p)
    {ys : List (Arc (J ⊕ E))} {h : History J E} (d : Decorated ys h)
    {vs : List (Visit Site I O)} (ex : ClassExpands q entry h vs) :
    ∃ raw, erase raw=vs ∧ Groups (classArc q) raw
      (ys.map (mapArc (publicLocation q entry exits))) := by
  induction d generalizing vs with
  | nil => cases ex; exact ⟨[],rfl,.nil⟩
  | idle p rest ih =>
    obtain ⟨port,e⟩ := rep p
    obtain ⟨raw,eq,g⟩ := ih ex
    have path : Path (classArc q) (publicLocation q entry exits p)
        [.stutter port] (publicLocation q entry exits p) := by
      rw [← e]
      exact Path.cons (f := classArc q) (.stutter port) (.nil _)
    exact ⟨.stutter port::raw,eq,Groups.cons path (by simp) g⟩
  | call i o rest ih =>
    cases ex with
    | cons _ _ r tail =>
      rename_i segment tailVisits
      obtain ⟨raw,eq,g⟩ := ih tail
      have path := route_to_path q exits _ _ _ r
      have ne : segment.map (Raw.visit (Site := Site) (I := I) (O := O)) ≠ [] := by
        intro empty
        rw [empty] at path
        exact (public_input_output_disjoint q exits (entry i).1 (entry i).2 o) path.nil_end
      refine ⟨_ ++ raw,?_,Groups.cons path ne g⟩
      rw [erase_append,erase_visits,eq]

theorem insulated_ordinary_iff [DecidableEq Site]
    (q : Admissible Site I O E C) (entry : J → Site × I)
    (exits : PublicExits q) (inject : Function.Injective entry)
    (ins : Insulated q entry)
    (rep : ∀ p : J ⊕ E, ∃ port : Port Site I O,
      q.classes.ofPort port = publicLocation q entry exits p)
    (components : Site → Component S I O) (s : Site → S)
    (ys : List (Arc (J ⊕ E))) :
    ordinaryQuotient q (fun j => behavior (components j) (s j))
      (ys.map (mapArc (publicLocation q entry exits))) ↔
    ∃ h, Decorated ys h ∧
      accepts (DirectedWiring.hidden ⟨components,q.wire⟩ entry) s h := by
  rw [ordinary_quotient_tagged]
  constructor
  · rintro ⟨raw,t,contract⟩
    obtain ⟨h,d,ex⟩ := decorated_groups_forward q entry exits inject ins ys raw
      ((contraction_blocks _ _ _).mp contract)
    exact ⟨h,d,(class_execution_iff q components entry s h).mpr ⟨erase raw,ex,t⟩⟩
  · rintro ⟨h,d,a⟩
    obtain ⟨vs,ex,t⟩ := (class_execution_iff q components entry s h).mp a
    obtain ⟨raw,eq,g⟩ := decorated_groups_backward q entry exits rep d ex
    exact ⟨raw,by rwa [eq],(contraction_blocks _ _ _).mpr g⟩

#print axioms insulated_ordinary_iff
end PriorArt.BoundaryInsulation

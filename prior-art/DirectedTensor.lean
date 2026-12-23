import IOLanguage
import DirectedWiring

/-!
# Directed tensor and its traversal-language interpretation

The analogue of disjoint juxtaposition in the gizmo framework forms a
product of independently owned states and tagged disjoint public ports.
There is no cross-side traversal until wiring is explicitly added.

This is the third operation of the restricted deterministic language
algebra: tensor here, directed static wiring and hiding in DirectedWiring.
A quotient by arbitrary undirected location equivalences would change this
model and is not asserted.
-/
namespace PriorArt.DirectedTensor
open Network IOLanguage

def tensor (c : Component S I O) (d : Component T J P) :
    Component (S × T) (I ⊕ J) (O ⊕ P) where
  cross := fun i s =>
    match i with
    | .inl a => (c.cross a s.1).map (fun (o,s') => (.inl o,(s',s.2)))
    | .inr b => (d.cross b s.2).map (fun (p,t') => (.inr p,(s.1,t')))

/-- Split a completed tensor history into its two interleaved projections.
    An unconnected tensor cannot cross from one summand to the other. -/
def separate : History (I ⊕ J) (O ⊕ P) →
    Option (History I O × History J P)
  | [] => some ([],[])
  | ((.inl i),(.inl o)) :: xs =>
    (separate xs).map (fun (left,right) => ((i,o)::left,right))
  | ((.inr j),(.inr p)) :: xs =>
    (separate xs).map (fun (left,right) => (left,(j,p)::right))
  | _ => none

/-- Exactly the shuffle-language construction on tagged directed ports.
    Both retained component states are accounted for, not merely outputs. -/
theorem tensor_trace (c : Component S I O) (d : Component T J P)
    (s : S) (t : T) (a : S) (b : T)
    (xs : History (I ⊕ J) (O ⊕ P)) :
    trace (tensor c d) (s,t) xs (a,b) ↔
    ∃ left right, separate xs = some (left,right) ∧
      trace c s left a ∧ trace d t right b := by
  induction xs generalizing s t with
  | nil =>
    constructor
    · intro h
      have eq : (s,t) = (a,b) := h
      cases eq
      exact ⟨[],[],rfl,rfl,rfl⟩
    · rintro ⟨left,right,sep,x,y⟩
      have eq : ([],[]) = (left,right) := Option.some.inj sep
      obtain ⟨rfl,rfl⟩ := Prod.mk.inj eq
      exact Prod.ext x y
  | cons ev xs ih =>
    rcases ev with ⟨inp,out⟩
    cases inp with
    | inl i =>
      cases out with
      | inl o =>
        cases h : c.cross i s with
        | none =>
          constructor
          · rintro ⟨u,e,_⟩
            simp [tensor,h] at e
          · rintro ⟨l,r,sep,lpath,rpath⟩
            cases e : separate xs with
            | none => simp [separate,e] at sep
            | some pair =>
              rcases pair with ⟨ls,rs⟩
              simp [separate,e] at sep
              obtain ⟨rfl,rfl⟩ := sep
              simp [trace,h] at lpath
        | some v =>
          rcases v with ⟨o',s'⟩
          by_cases same : o'=o
          · subst o'
            constructor
            · rintro ⟨u,e,p⟩
              simp [tensor,h] at e
              subst u
              obtain ⟨l,r,sep,lpath,rpath⟩ := (ih s' t).mp p
              exact ⟨(i,o)::l,r,by simp [separate,sep],⟨s',h,lpath⟩,rpath⟩
            · rintro ⟨l,r,sep,lpath,rpath⟩
              cases e : separate xs with
              | none => simp [separate,e] at sep
              | some pair =>
                rcases pair with ⟨ls,rs⟩
                simp [separate,e] at sep
                obtain ⟨rfl,rfl⟩ := sep
                obtain ⟨u,step,tail⟩ := lpath
                rw [h] at step
                have same := congrArg Prod.snd (Option.some.inj step)
                change s'=u at same
                subst u
                exact ⟨(s',t),by simp [tensor,h],(ih s' t).mpr ⟨ls,rs,e,tail,rpath⟩⟩
          · constructor
            · rintro ⟨u,e,_⟩
              simp [tensor,h,same] at e
            · rintro ⟨l,r,sep,lpath,rpath⟩
              cases e : separate xs with
              | none => simp [separate,e] at sep
              | some pair =>
                rcases pair with ⟨ls,rs⟩
                simp [separate,e] at sep
                obtain ⟨rfl,rfl⟩ := sep
                obtain ⟨u,step,_⟩ := lpath
                rw [h] at step
                exact (same (congrArg Prod.fst (Option.some.inj step))).elim
      | inr p =>
        constructor
        · rintro ⟨u,e,_⟩
          cases h : c.cross i s <;> simp [tensor,h] at e
        · simp [separate]
    | inr j =>
      cases out with
      | inl o =>
        constructor
        · rintro ⟨u,e,_⟩
          cases h : d.cross j t <;> simp [tensor,h] at e
        · simp [separate]
      | inr p =>
        cases h : d.cross j t with
        | none =>
          constructor
          · rintro ⟨u,e,_⟩
            simp [tensor,h] at e
          · rintro ⟨l,r,sep,lpath,rpath⟩
            cases e : separate xs with
            | none => simp [separate,e] at sep
            | some pair =>
              rcases pair with ⟨ls,rs⟩
              simp [separate,e] at sep
              obtain ⟨rfl,rfl⟩ := sep
              simp [trace,h] at rpath
        | some v =>
          rcases v with ⟨p',t'⟩
          by_cases same : p'=p
          · subst p'
            constructor
            · rintro ⟨u,e,path⟩
              simp [tensor,h] at e
              subst u
              obtain ⟨l,r,sep,lpath,rpath⟩ := (ih s t').mp path
              exact ⟨l,(j,p)::r,by simp [separate,sep],lpath,⟨t',h,rpath⟩⟩
            · rintro ⟨l,r,sep,lpath,rpath⟩
              cases e : separate xs with
              | none => simp [separate,e] at sep
              | some pair =>
                rcases pair with ⟨ls,rs⟩
                simp [separate,e] at sep
                obtain ⟨rfl,rfl⟩ := sep
                obtain ⟨u,step,tail⟩ := rpath
                rw [h] at step
                have same := congrArg Prod.snd (Option.some.inj step)
                change t'=u at same
                subst u
                exact ⟨(s,t'),by simp [tensor,h],(ih s t').mpr ⟨ls,rs,e,lpath,tail⟩⟩
          · constructor
            · rintro ⟨u,e,_⟩
              simp [tensor,h,same] at e
            · rintro ⟨l,r,sep,lpath,rpath⟩
              cases e : separate xs with
              | none => simp [separate,e] at sep
              | some pair =>
                rcases pair with ⟨ls,rs⟩
                simp [separate,e] at sep
                obtain ⟨rfl,rfl⟩ := sep
                obtain ⟨u,step,_⟩ := rpath
                rw [h] at step
                exact (same (congrArg Prod.fst (Option.some.inj step))).elim

/-- Taking the public language commutes with tensor. -/
theorem tensor_language (c : Component S I O) (d : Component T J P)
    (s : S) (t : T) (xs : History (I ⊕ J) (O ⊕ P)) :
    accepts (tensor c d) (s,t) xs ↔
    ∃ l r, separate xs = some (l,r) ∧ accepts c s l ∧ accepts d t r := by
  constructor
  · rintro ⟨⟨a,b⟩,p⟩
    obtain ⟨l,r,sep,x,y⟩ := (tensor_trace c d s t a b xs).mp p
    exact ⟨l,r,sep,⟨a,x⟩,⟨b,y⟩⟩
  · rintro ⟨l,r,sep,⟨a,x⟩,⟨b,y⟩⟩
    exact ⟨(a,b),(tensor_trace c d s t a b xs).mpr ⟨l,r,sep,x,y⟩⟩

#print axioms tensor_trace
#print axioms tensor_language
end PriorArt.DirectedTensor

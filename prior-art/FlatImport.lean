import TypedElaboration

/-!
# Constructive import of any nonempty finite S/L circuit

A balanced, transparent tree exposes all leaf inlets and outlets. A
single boundary adapter installs the original flat connections, including
arbitrary cross-subtree wires and feedback. The adapter is structural
only: it owns no store or programmable transition. The theorem below
certifies exact table preservation, not just a sample traversal.
-/
namespace PriorArt.FlatImport
open Certificate TypedElaboration ScopedHierarchy

structure Exposed (n : Nat) where
  blueprint : Blueprint (2*n) (3*n)
  size : count blueprint = n
  input_eq : ∀ p : Fin (2*n), (enter blueprint p).1.val = p.val / 2 ∧
    (enter blueprint p).2.val = p.val % 2
  output_eq : ∀ (s : Fin (count blueprint)) (p : Fin 3),
    ∃ h : 3*s.val+p.val < 3*n,
      destination blueprint s p = .inr ⟨3*s.val+p.val,h⟩

def leafExpose : Exposed 1 where
  blueprint := .leaf
  size := rfl
  input_eq := by
    intro p
    have hp := p.isLt
    change (0 : Nat) = p.val / 2 ∧ p.val = p.val % 2
    omega
  output_eq := by
    intro s p
    have hs := s.isLt
    change s.val < 1 at hs
    have hp := p.isLt
    have h : 3*s.val+p.val < 3*1 := by omega
    refine ⟨h,?_⟩
    change (Sum.inr p : Destination 1 3) = _
    congr 1
    apply Fin.ext
    change p.val = 3*s.val+p.val
    omega

def splitPort {l r : Nat} (p : Fin (l+r)) : Fin l ⊕ Fin r :=
  if h : p.val < l then .inl ⟨p.val,h⟩
  else .inr ⟨p.val-l,by have := p.isLt; omega⟩

def combineBlueprint (a : Exposed l) (b : Exposed r) : Blueprint (2*(l+r)) (3*(l+r)) :=
  .join a.blueprint b.blueprint
    (fun p => splitPort (l:=2*l) (r:=2*r) (Fin.cast (by omega) p))
    (fun p => .inr ⟨p.val,by have := p.isLt; omega⟩)
    (fun p => .inr ⟨3*l+p.val,by have := p.isLt; omega⟩)

def combineExpose (a : Exposed l) (b : Exposed r) : Exposed (l+r) where
  blueprint := combineBlueprint a b
  size := by simp [combineBlueprint,count,a.size,b.size]
  input_eq := by
    intro p
    have hp := p.isLt
    by_cases h : p.val < 2*l
    · simp only [combineBlueprint,enter,splitPort,Fin.coe_cast,dif_pos h,leftAddr]
      have z := a.input_eq ⟨p.val,h⟩
      exact z
    · have hr : p.val-2*l < 2*r := by omega
      simp only [combineBlueprint,enter,splitPort,Fin.coe_cast,dif_neg h,rightAddr]
      have z := b.input_eq ⟨p.val-2*l,hr⟩
      simp only at z
      rw [z.1,z.2,a.size]
      omega
  output_eq := by
    intro s p
    have hs := s.isLt
    change s.val < count a.blueprint + count b.blueprint at hs
    have hp := p.isLt
    have h : 3*s.val+p.val < 3*(l+r) := by rw [a.size,b.size] at hs; omega
    refine ⟨h,?_⟩
    by_cases hL : s.val < count a.blueprint
    · obtain ⟨ha,hd⟩ := a.output_eq ⟨s.val,hL⟩ p
      simp only [combineBlueprint,destination,dif_pos hL,hd,route]
    · have hR : s.val-count a.blueprint < count b.blueprint := by omega
      obtain ⟨hb,hd⟩ := b.output_eq ⟨s.val-count a.blueprint,hR⟩ p
      simp only [combineBlueprint,destination,dif_neg hL,hd,route]
      congr 1
      apply Fin.ext
      simp only
      rw [a.size] at hL ⊢
      omega

/-- Split until singleton in logarithmic depth; no padding or dummy bits. -/
def balancedExpose (n : Nat) (positive : 0 < n) : Exposed n :=
  if h : n = 1 then h.symm ▸ leafExpose
  else
    let l := n/2
    let r := n-l
    have hl : 0 < l := by omega
    have hr : 0 < r := by omega
    have hs : l+r = n := by omega
    hs ▸ combineExpose (balancedExpose l hl) (balancedExpose r hr)
termination_by n
decreasing_by all_goals omega

def address (n : Nat) (s : Fin n) (p : Fin 2) : Fin (2*n) :=
  ⟨2*s.val+p.val,by have := s.isLt; have := p.isLt; omega⟩

/-- Global table with typed destinations. Each entry names an actual
pre-existing leaf, not a copy or virtual register. -/
abbrev WireTable (n o : Nat) := Fin n → Fin 3 → Destination n o

def imported (n o : Nat) (positive : 0 < n) (w : WireTable n o) :
    Blueprint (2*n) o :=
  let x := balancedExpose n positive
  .wrap x.blueprint id (fun p =>
    let s : Fin n := ⟨p.val/3,by have := p.isLt; omega⟩
    let q : Fin 3 := ⟨p.val%3,by omega⟩
    match w s q with
    | .inl a => .inl (address n a.1 a.2)
    | .inr e => .inr e)

theorem imported_count (n o : Nat) (positive : 0 < n) (w : WireTable n o) :
    count (imported n o positive w) = n :=
  (balancedExpose n positive).size

theorem imported_wire (n o : Nat) (positive : 0 < n) (w : WireTable n o)
    (s : Fin (count (imported n o positive w))) (p : Fin 3) :
    encodeDest (destination (imported n o positive w) s p) =
    encodeDest (w (Fin.cast (imported_count n o positive w) s) p) := by
  let x := balancedExpose n positive
  have hs := s.isLt
  change s.val < count x.blueprint at hs
  have hp := p.isLt
  obtain ⟨h,hd⟩ := (balancedExpose n positive).output_eq s p
  have div : (3*s.val+p.val)/3 = s.val := by omega
  have mod : (3*s.val+p.val)%3 = p.val := by omega
  have hsN : s.val < n := by simpa [x.size] using hs
  have eqs : (⟨(3*s.val+p.val)/3,by omega⟩ : Fin n) =
      Fin.cast (imported_count n o positive w) s := Fin.ext div
  have eqp : (⟨(3*s.val+p.val)%3,by omega⟩ : Fin 3) = p := Fin.ext mod
  simp only [imported,destination]
  rw [hd]
  dsimp only
  rw [eqs,eqp]
  cases hw : w (Fin.cast (imported_count n o positive w) s) p with
  | inr e => rfl
  | inl a =>
    have hA := x.input_eq (address n a.1 a.2)
    have hf := a.2.isLt
    simp only [encodeDest,encodeEntry]
    rw [hA.1,hA.2]
    simp only [address]
    congr <;> omega


def typedPosValid (n o : Nat) : Position → Bool
  | .inlet s p => s < n && p < 2
  | .exit p => p < o

def decodePos (n o : Nat) (p : Position) (h : typedPosValid n o p = true) :
    Destination n o :=
  match p with
  | .inlet s p => .inl (⟨s,by
      simp only [typedPosValid,Bool.and_eq_true,decide_eq_true_eq] at h
      exact h.1⟩,⟨p,by
      simp only [typedPosValid,Bool.and_eq_true,decide_eq_true_eq] at h
      exact h.2⟩)
  | .exit p => .inr ⟨p,by simpa [typedPosValid] using h⟩

theorem decodePos_exact (n o : Nat) (p : Position) (h : typedPosValid n o p = true) :
    encodeDest (decodePos n o p h) = p := by cases p <;> rfl

/-- Decidable trust boundary for the finite untyped table. The check tests
every site and wire, not the result of running some program. -/
def validSL (c : Circuit) : Bool :=
  let n := c.sites.length
  c.sites.all (fun s => decide (s.component = sl) && s.wires.length == 3 &&
    s.wires.all (typedPosValid n c.exitCount))

theorem checkedSite (c : Circuit) (h : validSL c = true) (s : Fin c.sites.length) :
    c.sites[s.val].component = sl ∧ c.sites[s.val].wires.length = 3 ∧
      ∀ p ∈ c.sites[s.val].wires, typedPosValid c.sites.length c.exitCount p = true := by
  have z := List.all_eq_true.mp h _ (List.getElem_mem s.isLt)
  simpa only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.all_eq_true, and_assoc] using z

def sourceWire (c : Circuit) (h : validSL c = true) (s : Fin c.sites.length) (p : Fin 3) :
    Position :=
  c.sites[s.val].wires[p.val]'(by rw [(checkedSite c h s).2.1]; exact p.isLt)

theorem sourceWire_valid (c : Circuit) (h : validSL c = true) (s : Fin c.sites.length)
    (p : Fin 3) : typedPosValid c.sites.length c.exitCount (sourceWire c h s p) = true :=
  (checkedSite c h s).2.2 _ (List.getElem_mem (by rw [(checkedSite c h s).2.1]; exact p.isLt))

def tableOf (c : Circuit) (h : validSL c = true) : WireTable c.sites.length c.exitCount :=
  fun s p => decodePos c.sites.length c.exitCount (sourceWire c h s p)
    (sourceWire_valid c h s p)

def importValid (c : Circuit) (positive : 0 < c.sites.length) (h : validSL c = true) :
    Blueprint (2*c.sites.length) c.exitCount :=
  imported c.sites.length c.exitCount positive (tableOf c h)

/-- General exact round trip. In particular the physical-state ordering,
all three wires for every component, and the external exit count are
identical. No dummy switch, copying or global computed wire is introduced. -/
theorem flatten_import (c : Circuit) (positive : 0 < c.sites.length) (h : validSL c = true) :
    flatten (importValid c positive h) = c := by
  let b := importValid c positive h
  have hc : count b = c.sites.length := imported_count _ _ _ _
  have he : (flatten b).exitCount = c.exitCount := rfl
  have hl : (flatten b).sites.length = c.sites.length := by rw [flatten_count,hc]
  have hs : (flatten b).sites = c.sites := by
    apply List.ext_getElem hl
    intro j hj hj'
    let k : Fin (count b) := ⟨j,by rwa [flatten_count] at hj⟩
    have z := flat_site b k
    have eq : (flatten b).sites[j] = flatSite b k :=
      Option.some.inj ((List.getElem?_eq_getElem hj).symm.trans z)
    rw [eq]
    have ck := checkedSite c h ⟨j,hj'⟩
    cases orig : c.sites[j] with
    | mk comp wires =>
      change c.sites[j].component = sl ∧ c.sites[j].wires.length = 3 ∧ _ at ck
      rw [orig] at ck
      have hcomp := ck.1
      change comp = sl at hcomp
      subst comp
      change Site.mk sl (List.ofFn fun p : Fin 3 =>
        encodeDest (destination b k p)) = Site.mk sl wires
      congr 1
      apply List.ext_getElem
      · simp [ck.2.1]
      · intro q hq hq'
        have qlt : q < 3 := by rwa [ck.2.1] at hq'
        let p : Fin 3 := ⟨q,qlt⟩
        have z := imported_wire c.sites.length c.exitCount positive (tableOf c h) k p
        rw [List.getElem_ofFn]
        change encodeDest (destination b k p) = wires[q]
        calc
          encodeDest (destination b k p) = _ := z
          _ = wires[q] := by
            unfold tableOf
            rw [decodePos_exact]
            unfold sourceWire
            simp only [Fin.coe_cast]
            have zz : c.sites[j].wires = wires := congrArg Site.wires orig
            have hleft : q < c.sites[j].wires.length := by rw [zz]; exact hq'
            exact Option.some.inj (by
              calc
                some (c.sites[j].wires[q]'hleft) = c.sites[j].wires[q]? :=
                  (List.getElem?_eq_getElem hleft).symm
                _ = wires[q]? := congrArg (fun l : List Position => l[q]?) zz
                _ = some wires[q] := List.getElem?_eq_getElem hq')
  cases c
  cases hf : flatten b
  simp only [hf,Circuit.mk.injEq] at hs he ⊢
  exact ⟨hs,he⟩

/-- Reject malformed and empty untrusted circuits before any execution.
The dependent result is accompanied by the exact mathematical equality. -/
def importCircuit (c : Circuit) : Option (Blueprint (2*c.sites.length) c.exitCount) :=
  if hp : 0 < c.sites.length then
    if h : validSL c = true then some (importValid c hp h) else none
  else none

theorem importCircuit_exact {c : Circuit} {b : Blueprint (2*c.sites.length) c.exitCount}
    (h : importCircuit c = some b) : flatten b = c := by
  unfold importCircuit at h
  split at h
  · rename_i hp
    split at h
    · rename_i hv
      have eq := Option.some.inj h
      subst b
      exact flatten_import c hp hv
    · contradiction
  · contradiction

#print axioms combineExpose
#print axioms balancedExpose
#print axioms imported_wire
#print axioms flatten_import
#print axioms importCircuit_exact
end PriorArt.FlatImport

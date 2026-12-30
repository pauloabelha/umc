import Model
import Preload

/-!
Concrete cut projection on the periodic strip. A cut with index k
precedes row k+1. The isolated tail uses the repeated device also at
its new head, so a left exit from that head is discarded. No point
outside the first row can receive any external preload.
-/
namespace Strip
open BatchCuts

variable {w : Nat}

namespace Projection

def tail (B : Board w) : Board w where
  head := B.body
  body := B.body
  start := fun _ => 0

def shift (k : Nat) (v : Site w) : Site w := (k+1+v.1, v.2)

def lower (k : Nat) (v : Site w) : Option (Site w) :=
  if k < v.1 then some (v.1-(k+1), v.2) else none

theorem lower_iff (k : Nat) (v u : Site w) :
    lower k v = some u ↔ v = shift k u := by
  rcases v with ⟨n,i⟩
  rcases u with ⟨m,j⟩
  simp [lower,shift]
  constructor
  · rintro ⟨a,b,e⟩
    exact ⟨by omega,e⟩
  · rintro ⟨a,e⟩
    exact ⟨by omega,by omega,e⟩

theorem dev_shift (B : Board w) (k : Nat) (v : Site w) :
    dev B (shift k v) = dev (tail B) v := by
  simp [dev,shift,tail]

theorem land_shift (k n : Nat) (v : Site w) (p : Port w) :
    land (k+1+n) p = some (shift k v) ↔ land n p = some v := by
  rcases v with ⟨m,j⟩
  cases p with
  | stop => simp [land]
  | here i => simp [land, shift]
  | right i => simp [land, shift, Nat.add_assoc]
  | left i =>
    by_cases eq : n = 0
    · simp [land,shift,eq]; omega
    · simp [land,shift,eq]; omega

theorem mass_shift (B : Board w) (k : Nat) (u v : Site w) (i : Nat) :
    (net B).mass (shift k u) (shift k v) i = (net (tail B)).mass u v i := by
  simp only [net,dest,dev_shift]
  change (if land (k+1+u.1) ((dev (tail B) u).out i) = some (shift k v)
    then (dev (tail B) u).load else 0) = _
  simp only [land_shift]

theorem row_shift (w k n : Nat) :
    (row w n).map (shift k) = row w (k+1+n) := by
  simp [row, shift, Function.comp_def]

def outside (k : Nat) (v : Site w) : List (Site w) :=
  if v.1 = 0 then row w k else []

theorem preds_shift (k : Nat) (u : Site w) :
    preds (shift k u) = (preds u).map (shift k) ++ outside k u := by
  rcases u with ⟨n,i⟩
  cases n with
  | zero => simp [preds, shift, outside, List.map_append, row_shift]
  | succ n =>
    simp only [preds, outside, show shift k (n+1,i) = (k+1+(n+1),i) from rfl]
    simp [List.map_append, row_shift, Nat.add_assoc]; congr 1

def region (B : Board w) (k : Nat) : Region (net B) (net (tail B)) where
  up := shift k
  down := lower k
  down_iff := lower_iff k
  external := outside k
  load u := congrArg Device.load (dev_shift B k u)
  mass := mass_shift B k
  pred := preds_shift k

def cone (B : Board w) (d : Nat) : Cone (net (tail B)) where
  embed := shift d
  depth := Prod.fst
  deeper v := by simp [shift]
  outside := outside d
  same_load := (region (tail B) d).load
  same_output := (region (tail B) d).mass
  edges := (region (tail B) d).pred

theorem preload_head (B : Board w) (k : Nat) (W : List (Site w)) (j : Lane w) :
    (region B k).preload W (0,j) = flux B W k j := by
  simp [Region.preload,region,shift,outside,flux]

theorem nested_head (B : Board w) (k d : Nat) (W : List (Site w)) (j : Lane w) :
    entries (cone B d) ((region B k).project W) (0,j) = flux B W (k+1+d) j := by
  change fromSites (net (tail B)) (count ((region B k).project W))
    (shift d (0,j)) (row w d) = _
  rw [← (region B k).from_up]
  change fromSites (net B) (count W) (shift k (shift d (0,j))) ((row w d).map (shift k)) = _
  rw [row_shift]
  rfl

theorem used_tail (B : Board w) (k : Nat) (W : List (Site w))
    (used : ∃ v ∈ W, k < v.1) : (region B k).project W ≠ [] := by
  obtain ⟨⟨n,i⟩, mem, gt⟩ := used
  apply (region B k).nonempty (u := (n-(k+1), i))
  change (k+1+(n-(k+1)),i) ∈ W
  have eq : k+1+(n-(k+1)) = n := by omega
  rwa [eq]

end Projection

open Projection

/-- Sound at every finite legal prefix, independently of which legal
    schedule is used for a hypothetical finite stabilising history. -/
theorem cut {B : Board w} {W z : List (Site w)} {k l : Nat}
    (hw : Legal (net B) (init B) W) (hz : Quiet (net B) (init B) (count z))
    (lt : k < l) (used : ∃ v ∈ W, k < v.1)
    (cmp : ∀ j, flux B W k j ≤ flux B W l j) : False := by
  obtain ⟨d,rfl⟩ : ∃ d, l = k+1+d := ⟨l-(k+1),by omega⟩
  have empty : ∀ u, init B ((region B k).up u) = 0 := by
    intro u
    simp [region,shift,init]
  refine (region B k).obstruction empty hw (used_tail B k W used) (cone B d) ?_ hz
  rintro ⟨n,j⟩
  cases n with
  | zero => rw [preload_head,nested_head]; exact cmp j
  | succ n =>
    simp [Region.preload,region,outside,fromSites]

private theorem member_of_count {V : Type} [DecidableEq V] {L : List V} {v : V}
    (h : 0 < count L v) : v ∈ L := List.count_pos_iff.mp h

/-- The entry-vector formulation. A positive inner flux implies that a
    site has fired inside the outer tail. -/
theorem nested_cut {B : Board w} {W z : List (Site w)} {k l : Nat}
    (hw : Legal (net B) (init B) W) (hz : Quiet (net B) (init B) (count z))
    (lt : k < l) (nonzero : ∃ j, 0 < flux B W k j)
    (cmp : ∀ j, flux B W k j ≤ flux B W l j) : False := by
  refine cut hw hz lt ?_ cmp
  obtain ⟨j,hj⟩ := nonzero
  have pos := Nat.lt_of_lt_of_le hj (cmp j)
  apply Classical.byContradiction
  intro h
  have zero : ∀ v ∈ row w l, count W v = 0 := by
    intro v hv
    obtain ⟨i,_,rfl⟩ := List.mem_map.mp hv
    exact Nat.eq_zero_of_not_pos (fun p =>
      h ⟨(l,i),member_of_count p,lt⟩)
  unfold flux at pos
  generalize row w l = xs at pos zero
  induction xs with
  | nil => simp [fromSites] at pos
  | cons v vs ih =>
    have hv : count W v = 0 := zero v (by simp)
    simp only [fromSites,hv,sent,Nat.zero_add] at pos
    exact ih pos (fun t ht => zero t (List.mem_cons_of_mem _ ht))

#print axioms cut
#print axioms nested_cut
end Strip

import Std

/-!
A constructive centreline embedding for finite directed networks after
fan-in has been factored into binary merges. This is NOT a mechanical
clearance or stock-component theorem. Coordinates count integer cells.
The two transport surfaces are separated by the unique lane interior.
-/
namespace UMC.DepthLanes

structure Point where
  x : Nat
  y : Nat
  z : Nat
  deriving DecidableEq, Repr

structure Edge where
  outX : Nat
  inX : Nat
  lane : Nat
  deriving DecidableEq

def Shaft (e : Edge) (p : Point) : Prop :=
  p.z = 0 ∧ (p.x = e.outX ∨ p.x = e.inX)

def Upper (H : Nat) (e : Edge) (p : Point) : Prop :=
  0 < p.z ∧ p.x = e.outX ∧ p.y + p.z = H

def Lower (e : Edge) (p : Point) : Prop :=
  0 < p.z ∧ p.x = e.inX ∧ p.y = p.z + 4

def Interior (H : Nat) (e : Edge) (p : Point) : Prop :=
  0 < p.z ∧ p.z = e.lane ∧ p.z + 4 < p.y ∧ p.y + p.z < H

def Region (H : Nat) (e : Edge) (p : Point) : Prop :=
  Shaft e p ∨ Upper H e p ∨ Lower e p ∨ Interior H e p

def DistinctPorts (a b : Edge) : Prop :=
  a.outX ≠ b.outX ∧ a.outX ≠ b.inX ∧ a.inX ≠ b.outX ∧ a.inX ≠ b.inX

/-- Different edges cannot occupy the same centreline cell, provided each
    port owns a shaft and the horizontal lanes have different depths. -/
theorem disjoint (H : Nat) (a b : Edge) (ports : DistinctPorts a b)
    (lanes : a.lane ≠ b.lane) (p : Point) :
    ¬ (Region H a p ∧ Region H b p) := by
  rintro ⟨ha, hb⟩
  rcases ports with ⟨oo, oi, io, ii⟩
  rcases ha with ha | ha | ha | ha <;> rcases hb with hb | hb | hb | hb <;>
    simp only [Shaft, Upper, Lower, Interior] at ha hb <;>
    rcases ha with ⟨ha₁, ha₂⟩ <;> rcases hb with ⟨hb₁, hb₂⟩
  · rcases ha₂ with h | h <;> rcases hb₂ with k | k <;> omega
  all_goals first | omega | (rcases ha₂ with ⟨ha₂, ha₃⟩ <;> omega) |
    (rcases hb₂ with ⟨hb₂, hb₃⟩ <;> omega) |
    (rcases ha₂ with ⟨ha₂, ha₃⟩ <;> rcases hb₂ with ⟨hb₂, hb₃⟩ <;> omega)

def dist (e : Edge) : Nat := max e.outX e.inX - min e.outX e.inX

def walkX (e : Edge) (k : Nat) : Nat :=
  if e.outX ≤ e.inX then e.outX + k else e.outX - k

theorem walk_start (e : Edge) : walkX e 0 = e.outX := by
  simp [walkX]

theorem walk_end (e : Edge) : walkX e (dist e) = e.inX := by
  unfold walkX dist
  split <;> omega

/-- Outgoing lift and incoming drop occupy only their own shaft. -/
theorem out_shaft (H : Nat) (e : Edge) (h : Nat) :
    Region H e ⟨e.outX, h, 0⟩ := by
  exact Or.inl ⟨rfl, Or.inl rfl⟩

theorem in_shaft (H : Nat) (e : Edge) (h : Nat) :
    Region H e ⟨e.inX, h, 0⟩ := by
  exact Or.inl ⟨rfl, Or.inr rfl⟩

/-- The outward ramp descends by one height cell for every depth cell. -/
theorem outward (H : Nat) (e : Edge) (k : Nat) (hk : k ≤ H) :
    Region H e ⟨e.outX, H-k, k⟩ := by
  cases k with
  | zero => exact out_shaft H e H
  | succ k =>
    apply Or.inr; apply Or.inl
    change 0 < k+1 ∧ e.outX = e.outX ∧ H-(k+1)+(k+1)=H
    exact ⟨by omega,rfl,by omega⟩

/-- The inbound ramp is the same slope in the opposite depth direction. -/
theorem inbound (H : Nat) (e : Edge) (k : Nat) :
    Region H e ⟨e.inX, k+4, k⟩ := by
  cases k with
  | zero => exact in_shaft H e 4
  | succ k =>
    apply Or.inr; apply Or.inr; apply Or.inl
    change 0 < k+1 ∧ e.inX=e.inX ∧ k+1+4=k+1+4
    exact ⟨by omega,rfl,rfl⟩

/-- With enough height, the horizontal span descends between the two
    surfaces and traverses its own unique depth lane. -/
theorem across (H : Nat) (e : Edge) (k : Nat)
    (pos : 0 < e.lane) (hk : k ≤ dist e)
    (height : 2*e.lane + dist e + 6 ≤ H) :
    Region H e ⟨walkX e k, H-e.lane-1-k, e.lane⟩ := by
  apply Or.inr; apply Or.inr; apply Or.inr
  change 0 < e.lane ∧ e.lane=e.lane ∧ e.lane+4 < H-e.lane-1-k ∧ H-e.lane-1-k+e.lane < H
  exact ⟨pos, rfl, by omega, by omega⟩

/-- At the edge's own port column, descend from the upper surface into
    the open lane. Endpoints are owned by the surface, not by another wire. -/
theorem upper_drop (H : Nat) (e : Edge) (h : Nat)
    (pos : 0 < e.lane) (low : e.lane+4 < h) (high : h+e.lane ≤ H) :
    Region H e ⟨e.outX,h,e.lane⟩ := by
  by_cases same : h+e.lane = H
  · exact Or.inr (Or.inl ⟨pos,rfl,same⟩)
  · apply Or.inr; apply Or.inr; apply Or.inr
    change 0 < e.lane ∧ e.lane=e.lane ∧ e.lane+4<h ∧ h+e.lane<H
    exact ⟨pos,rfl,low,by omega⟩

theorem lower_drop (H : Nat) (e : Edge) (h : Nat)
    (pos : 0 < e.lane) (low : e.lane+4 ≤ h) (high : h+e.lane < H) :
    Region H e ⟨e.inX,h,e.lane⟩ := by
  by_cases same : h = e.lane+4
  · exact Or.inr (Or.inr (Or.inl ⟨pos,rfl,same⟩))
  · apply Or.inr; apply Or.inr; apply Or.inr
    change 0 < e.lane ∧ e.lane=e.lane ∧ e.lane+4<h ∧ h+e.lane<H
    exact ⟨pos,rfl,by omega,high⟩

-- The discrete across segment makes one unit horizontal and one unit
-- downward progress per step, even when the x direction is reversed.
theorem walk_adjacent (e : Edge) (k : Nat) (hk : k < dist e) :
    walkX e (k+1) = walkX e k + 1 ∨ walkX e k = walkX e (k+1) + 1 := by
  unfold walkX dist at *
  by_cases le : e.outX ≤ e.inX
  · simp [le] <;> omega
  · simp [le] <;> omega

theorem across_step (H : Nat) (e : Edge) (k : Nat) (hk : k < dist e)
    (height : 2*e.lane + dist e + 6 ≤ H) :
    H-e.lane-1-k = (H-e.lane-1-(k+1))+1 := by omega

theorem lower_clearance (H : Nat) (e : Edge)
    (height : 2*e.lane + dist e + 6 ≤ H) :
    e.lane+4 < H-e.lane-1-dist e := by omega

#print axioms walk_adjacent
#print axioms across_step
#print axioms lower_clearance
#print axioms disjoint
#print axioms across
#print axioms walk_end
end UMC.DepthLanes

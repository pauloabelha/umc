import Std

/-! Exact arithmetic for source-derived proposed rocker inlet geometry.
Units are tenths of millimetres for coordinates, 1/10000 for sqrt(170).
The real-valued plane/contact derivation is documented separately.
These declarations certify rational endpoints and integer-scaled inequalities;
they do not formalize continuous rigid-body dynamics or stock geometry. -/
namespace UMC.Mechanics.InletCapture

def nearBox (x y z r : Nat) : Prop :=
  860 ≤ x ∧ x ≤ 940 ∧ 720 ≤ y ∧ y ≤ 740 ∧
  40 ≤ z ∧ z ≤ 60 ∧ 109 ≤ r ∧ r ≤ 111

theorem nonempty : nearBox 900 730 50 110 := by simp [nearBox]

/-- sqrt(170) in (13.0384,13.0385), by positive squared bounds. -/
theorem root_enclosure :
    130384*130384 < 170*10000*10000 ∧
    170*10000*10000 < 130385*130385 := by decide

/-- The ball's bounding box avoids both inlet wall bounding boxes and
the nearest other body's z lower face, along vertical free flight. -/
theorem other_bodies_clear {x y z r : Nat}
    (h : nearBox x y z r) :
    730+r < x ∧ x+r < 1070 ∧ z+r < 630 := by
  unfold nearBox at h
  omega

/-- A numerator for contact-centre height in 0.1 mm, denominator 130000.
s is the scaled positive square-root enclosure. -/
def heightNum (z r s : Nat) : Nat :=
  13*555*10000 + (r+20)*s + (325-z)*10000

theorem height_bounds {z r s : Nat}
    (hz : 40 ≤ z ∧ z ≤ 60)
    (hr : 109 ≤ r ∧ r ≤ 111)
    (hs : 130384 ≤ s ∧ s ≤ 130385) :
    704*130000 < heightNum z r s ∧
    heightNum z r s < 709*130000 := by
  have hlow : 129*130384 ≤ (r+20)*s :=
    Nat.mul_le_mul (by omega) hs.1
  have hhigh : (r+20)*s ≤ 131*130385 :=
    Nat.mul_le_mul (by omega) hs.2
  unfold heightNum
  omega

/-- The local tangent coordinate along the inlet slope is negative.
Its absolute value is (y-555 + 13*(325-z))*10000/s in tenths of mm.
It stays strictly inside the rectangular top face (half-length 2.5 sqrt170
mm, i.e. greater than 30 mm) for all integer-scaled path coordinates. -/
theorem tangent_interior {y z s : Nat}
    (hy : 700 ≤ y ∧ y ≤ 740) (hz : 40 ≤ z ∧ z ≤ 60)
    (hs : 130384 ≤ s ∧ s ≤ 130385) :
    270*s < ((y-555)+13*(325-z))*10000 ∧
    ((y-555)+13*(325-z))*10000 < 300*s ∧
    300*10000 < 25*s := by omega

/-- Exact source-domain conservative rational bounds imply that the
vertical fall is positive and lies between 1.1 and 3.6 mm. -/
theorem fall_bounds {x y z r s : Nat}
    (hx : nearBox x y z r)
    (hs : 130384 ≤ s ∧ s ≤ 130385) :
    heightNum z r s + 11*130000 < y*130000 ∧
    y*130000 < heightNum z r s + 36*130000 := by
  obtain ⟨_,_,hyl,hyh,hzl,hzh,hrl,hrh⟩ := hx
  obtain ⟨hl,hh⟩ := height_bounds ⟨hzl,hzh⟩ ⟨hrl,hrh⟩ hs
  omega

/-- Exact tighter endpoint calculations, denominator 130000, using
independent interval corners; units tenths of mm. -/
theorem endpoint_bounds :
    heightNum 60 109 130384 = 91619536 ∧
    heightNum 40 111 130385 = 92080435 := by decide

/-- Using y0 in [72,74] and the exact endpoints above, free-flight length
is in (1.168, 3.524) mm. At g=9810 mm/s², 15 ms and 27 ms strictly
bracket that flight time using 2d=g t². Fractions cross-multiplied. -/
theorem flight_time_endpoints :
    9810*15*15*130000*10 < 2*(720*130000-92080435)*1000000 ∧
    2*(740*130000-91619536)*1000000 < 9810*27*27*130000*10 := by decide

/-- Reject a wider x inlet under the same sufficient bounding-box rule,
and reject a release below the certified contact height. -/
theorem insufficient_inlet : ¬ (730 + 111 < 840) ∧
    700*130000 < heightNum 60 109 130384 := by decide

#print axioms nonempty
#print axioms root_enclosure
#print axioms other_bodies_clear
#print axioms height_bounds
#print axioms tangent_interior
#print axioms fall_bounds
#print axioms endpoint_bounds
#print axioms flight_time_endpoints
#print axioms insufficient_inlet
end UMC.Mechanics.InletCapture

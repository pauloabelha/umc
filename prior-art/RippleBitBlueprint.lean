import Certificate

/-! Exact finite wiring produced by rippleBlueprint(1). See
    emit-ripple-bit-lean.mjs; the arithmetic contract is separate. -/
namespace PriorArt.RippleBitBlueprint
open Certificate

def sl : Component := ⟨2,3,2,[⟨0,0,0,1⟩,⟨0,1,1,0⟩,⟨1,0,2,1⟩,⟨1,1,2,0⟩]⟩

def circuit : Circuit := ⟨[
    ⟨sl, [.inlet 9 1, .inlet 21 1, .inlet 1 0]⟩,
    ⟨sl, [.inlet 3 1, .inlet 3 1, .inlet 0 0]⟩,
    ⟨sl, [.inlet 7 1, .inlet 2 1, .inlet 3 0]⟩,
    ⟨sl, [.inlet 5 1, .inlet 0 1, .inlet 2 0]⟩,
    ⟨sl, [.inlet 33 1, .inlet 4 1, .inlet 5 0]⟩,
    ⟨sl, [.exit 0, .inlet 0 1, .inlet 4 0]⟩,
    ⟨sl, [.exit 1, .inlet 6 1, .inlet 7 0]⟩,
    ⟨sl, [.inlet 33 1, .inlet 2 1, .inlet 6 0]⟩,
    ⟨sl, [.inlet 8 1, .inlet 24 1, .inlet 9 0]⟩,
    ⟨sl, [.inlet 11 1, .inlet 11 1, .inlet 8 0]⟩,
    ⟨sl, [.inlet 22 1, .inlet 10 1, .inlet 11 0]⟩,
    ⟨sl, [.inlet 13 1, .inlet 8 1, .inlet 10 0]⟩,
    ⟨sl, [.inlet 4 1, .inlet 12 1, .inlet 13 0]⟩,
    ⟨sl, [.inlet 15 1, .inlet 8 1, .inlet 12 0]⟩,
    ⟨sl, [.inlet 14 1, .inlet 30 1, .inlet 15 0]⟩,
    ⟨sl, [.inlet 17 1, .inlet 17 1, .inlet 14 0]⟩,
    ⟨sl, [.inlet 28 1, .inlet 16 1, .inlet 17 0]⟩,
    ⟨sl, [.inlet 19 1, .inlet 14 1, .inlet 16 0]⟩,
    ⟨sl, [.inlet 6 1, .inlet 18 1, .inlet 19 0]⟩,
    ⟨sl, [.exit 2, .inlet 14 1, .inlet 18 0]⟩,
    ⟨sl, [.inlet 20 1, .inlet 12 1, .inlet 21 0]⟩,
    ⟨sl, [.inlet 23 1, .inlet 23 1, .inlet 20 0]⟩,
    ⟨sl, [.inlet 1 1, .inlet 22 1, .inlet 23 0]⟩,
    ⟨sl, [.inlet 25 1, .inlet 20 1, .inlet 22 0]⟩,
    ⟨sl, [.inlet 0 1, .inlet 24 1, .inlet 25 0]⟩,
    ⟨sl, [.inlet 27 1, .inlet 20 1, .inlet 24 0]⟩,
    ⟨sl, [.inlet 26 1, .inlet 18 1, .inlet 27 0]⟩,
    ⟨sl, [.inlet 29 1, .inlet 29 1, .inlet 26 0]⟩,
    ⟨sl, [.inlet 1 1, .inlet 28 1, .inlet 29 0]⟩,
    ⟨sl, [.inlet 31 1, .inlet 26 1, .inlet 28 0]⟩,
    ⟨sl, [.inlet 2 1, .inlet 30 1, .inlet 31 0]⟩,
    ⟨sl, [.exit 2, .inlet 26 1, .inlet 30 0]⟩,
    ⟨sl, [.exit 0, .exit 1, .inlet 33 0]⟩,
    ⟨sl, [.exit 2, .exit 2, .inlet 32 0]⟩
  ], 3⟩

def template : List Nat := [0, 0, 1, 1, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0]
def entry (carry : Bool) : Position := if carry then .inlet 16 1 else .inlet 10 1
def aSite : Nat := 0
def bSite : Nat := 32
end PriorArt.RippleBitBlueprint


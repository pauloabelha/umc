import RippleBitBlueprint

/-! The finite 1-bit ripple arithmetic contract is stated independently
    of its generated wiring. Each legal input begins with paired operand
    storage, restored private marks, and carry encoded as physical rail. -/
namespace PriorArt.RippleBit
open Certificate Common RippleBitBlueprint

def encode (a b : Bool) : List Nat :=
  (((template.set aSite a.toNat).set (aSite+1) a.toNat).set bSite b.toNat).set (bSite+1) b.toNat

def total (a b c : Bool) : Nat := a.toNat + b.toNat + c.toNat

def sumBit (a b c : Bool) : Bool := total a b c % 2 == 1

def carryBit (a b c : Bool) : Nat := total a b c / 2

def cost (a c : Bool) : Nat := 36 + 12*c.toNat + 2*(a != c).toNat

def claim (a b c : Bool) : Claim :=
  ⟨⟨entry c, encode a b⟩, ⟨.exit (carryBit a b c), encode a (sumBit a b c)⟩, cost a c⟩

/-- Check all eight concrete initial states using the exact primitive
    table and fixed wiring, including all auxiliary bits at the first exit. -/
theorem checked (a b c : Bool) : check circuit (claim a b c) = true := by
  cases a <;> cases b <;> cases c <;> decide

theorem full_adder (a b c : Bool) :
    FirstExit (advance circuit) (fun s => ready s = true)
      (claim a b c).initial (claim a b c).expected (cost a c) :=
  check_sound (checked a b c)

/-- Independent local port count on the actual primitive rule. No trace is
    supplied by the generator. S and L costs are measured separately. -/
def countPorts : Nat → Config → Option (Nat × Nat)
  | 0, s => if ready s then some (0,0) else none
  | n+1, s => match s.pos with
    | .exit _ => none
    | .inlet _ p => do
      let t ← advance circuit s
      let (sCnt,lCnt) ← countPorts n t
      return (sCnt + (if p = 0 then 1 else 0), lCnt + (if p = 1 then 1 else 0))

theorem exact_port_count (a b c : Bool) :
    countPorts (cost a c) (claim a b c).initial = some (cost a c / 2, cost a c / 2) := by
  cases a <;> cases b <;> cases c <;> decide

/-- Breaking either carry exit cannot satisfy the contract. This mutation
    takes the first carry-0 route to the explicit failure exit. -/
def brokenCarry : Circuit :=
  { circuit with sites := circuit.sites.map fun s =>
      { s with wires := s.wires.map fun p => if p == .exit 0 then .exit 2 else p } }

theorem rejects_broken_carry : check brokenCarry (claim false false false) = false := by decide

#print axioms checked
#print axioms full_adder
#print axioms exact_port_count
#print axioms rejects_broken_carry
end PriorArt.RippleBit

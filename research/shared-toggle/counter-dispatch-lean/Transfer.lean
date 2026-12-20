import CounterDispatch

namespace UMC.CounterDispatch

open UMC.CounterLimbs

def aLoop : Inlet := (.a,.dec)
def bAdd : Inlet := (.b,.inc)

/-- Two physical instruction ports. A DEC+ goes to B INC, B INC goes
    to A DEC, and A DEC-zero halts. The other ordinary wires are cut. -/
def transferWiring : Wiring :=
  ⟨⟨.cut,.next bAdd,.halt⟩,⟨.next aLoop,.cut,.cut⟩⟩

/-- Opening just A's positive exit. -/
def interrupted : Wiring :=
  {transferWiring with a := {transferWiring.a with positive := .cut}}

/-- A second test routes A DEC+ back to its own inlet, so multiple
    consecutive calls use exactly the same tag and bank. -/
def drainWiring : Wiring :=
  {transferWiring with a := {transferWiring.a with positive := .next aLoop}}

private theorem nonemptyScan (dir : Direction) (word : List Bool) (nonempty : word ≠ []) :
    (scan dir word).bits ≠ [] := by
  intro empty
  have lengths := scan_length dir word
  rw [empty] at lengths
  exact nonempty (List.length_eq_zero_iff.1 lengths.symm)

theorem transferDec (a b : List Bool) (aExists : a ≠ []) (positive : 0 < value a) :
    let out := scan .dec a
    run transferWiring (10 + out.visits + 6) (init aLoop a b) =
      some (init bAdd out.bits b) ∧ value out.bits + 1 = value a := by
  obtain ⟨transition, math⟩ := T.decrement a aExists positive
  exact ⟨segment transferWiring .a (physical b) transition, math⟩

theorem transferInc (a b : List Bool) (bExists : b ≠ [])
    (room : value b + 1 < capacity b) :
    let out := scan .inc b
    run transferWiring out.visits (init bAdd a b) =
      some (init aLoop a out.bits) ∧ value out.bits = value b + 1 := by
  obtain ⟨transition, math⟩ := T.increment b bExists room
  exact ⟨segment transferWiring .b (physical a) transition, math⟩

theorem transferHalt (a b : List Bool) (aExists : a ≠ []) (empty : value a = 0) :
    run transferWiring (10 + 2*a.length + 2*a.length + 2) (init aLoop a b) =
      some (.stopped .halt ⟨physical a, physical b⟩) :=
  segment transferWiring .a (physical b) (T.zero a aExists empty)

/-- The two wires simulate transfer for any adequate pair of widths.
    The returned B word is the physical output representation; its
    arithmetic value, not just the fact of halting, is certified. -/
theorem transferVerified (a b : List Bool) (aExists : a ≠ []) (bExists : b ≠ [])
    (fits : value a + value b < capacity b) :
    ∃ steps out, 0 < steps ∧
      run transferWiring steps (init aLoop a b) =
        some (.stopped .halt ⟨physical (List.replicate a.length false),physical out⟩) ∧
      value out = value a + value b ∧ out.length = b.length := by
  by_cases empty : value a = 0
  · refine ⟨10 + 2*a.length + 2*a.length + 2, b, by omega, ?_, by omega, rfl⟩
    have stages := transferHalt a b aExists empty
    have allZero := UMC.CounterTagged.zeroWord a empty
    have eq : physical a = physical (List.replicate a.length false) := congrArg physical allZero
    simpa only [← eq] using stages
  · have positive : 0 < value a := by omega
    let da := scan .dec a
    let ib := scan .inc b
    have room : value b + 1 < capacity b := by omega
    obtain ⟨first, drop⟩ := transferDec a b aExists positive
    obtain ⟨second, rises⟩ := transferInc da.bits b bExists room
    have drop' : value da.bits + 1 = value a := drop
    have rises' : value ib.bits = value b + 1 := rises
    have bWidth : ib.bits.length = b.length := scan_length .inc b
    have aWidth : da.bits.length = a.length := scan_length .dec a
    have sameCapacity : capacity ib.bits = capacity b := by
      rw [capacity_pow, capacity_pow, bWidth]
    have newFits : value da.bits + value ib.bits < capacity ib.bits := by omega
    have daExists : da.bits ≠ [] := nonemptyScan .dec a aExists
    have ibExists : ib.bits ≠ [] := nonemptyScan .inc b bExists
    obtain ⟨more, out, positiveMore, last, sum, width⟩ :=
      transferVerified da.bits ib.bits daExists ibExists newFits
    refine ⟨(10 + da.visits + 6 + ib.visits) + more, out,
      by omega, ?_, by omega, width.trans bWidth⟩
    rw [← aWidth]
    exact chain (chain first second) last
termination_by value a
decreasing_by omega

/-- The open wire is a distinct observable stop even though DEC updated
    bank A first. It cannot accidentally stimulate B. -/
theorem cutPositive (a b : List Bool) (aExists : a ≠ []) (positive : 0 < value a) :
    let out := scan .dec a
    run interrupted (10 + out.visits + 6) (init aLoop a b) =
      some (.stopped (.blocked .a .decremented) ⟨physical out.bits,physical b⟩) := by
  obtain ⟨transition, _⟩ := T.decrement a aExists positive
  exact segment interrupted .a (physical b) transition

/-- Nominal witness: move three units from A to B, which already holds one. -/
theorem transferWitness :
    run transferWiring 88 (init aLoop [true,true] [true,false,false]) =
      some (.stopped .halt ⟨physical [false,false],physical [false,false,true]⟩) := rfl

/-- A finite-capacity run is not a halt, and the inactive bank is not
    reset. One prior decrement remains committed in A. -/
theorem capacityWitness :
    run transferWiring 34 (init aLoop [true,false] [true,true]) =
      some (.stopped (.capacity .b) ⟨physical [false,false],physical [false,false]⟩) := rfl

theorem cutWitness :
    run interrupted 18 (init aLoop [true,true] [true,false,false]) =
      some (.stopped (.blocked .a .decremented) ⟨physical [false,true],physical [true,false,false]⟩) := rfl

/-- Three DEC-positive traversals must reenter the same bank without
    alternating with any other call, then the DEC-zero path halts. -/
theorem nonalternatingWitness :
    run drainWiring 76 (init aLoop [true,true] [true,false,false]) =
      some (.stopped .halt ⟨physical [false,false],physical [true,false,false]⟩) := rfl

#print axioms segment
#print axioms noEarlyStop
#print axioms transferDec
#print axioms transferInc
#print axioms transferVerified
#print axioms cutPositive
#print axioms transferWitness
#print axioms capacityWitness
#print axioms cutWitness
#print axioms nonalternatingWitness

end UMC.CounterDispatch

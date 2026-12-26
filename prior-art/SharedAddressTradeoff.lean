import SharedAddress4

namespace MarbleCore.SharedAddress
open PriorArt Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter
open RegisterCell

theorem marker_count (m side i : Nat) : (markerRows m side i).length = 6 := rfl

private theorem mulSum (xs : List Nat) (v : Nat) :
    (xs.map fun _ => v).sum = xs.length*v := by
  induction xs with
  | nil => simp
  | cons x xs ih => simp [ih,Nat.succ_mul,Nat.add_comm]

theorem footprint (m : Nat) : (circuit m).sites.length = 12*m+16 := by
  simp only [circuit,List.length_append,List.length_map,RegisterCell.circuit_size,List.length_flatMap,
    marker_count,mulSum,List.length_range]
  simp
  omega

def blueprint : TypedElaboration.Blueprint (2*(circuit 4).sites.length) (circuit 4).exitCount :=
  FlatImport.importValid (circuit 4) (by rw [four_size]; decide) four_valid

theorem blueprint_exact : TypedElaboration.flatten blueprint = circuit 4 :=
  FlatImport.flatten_import _ _ _

/-- Native execution for any matched starting state; retains all actual
helper stages and entire ready marker banks. -/
theorem audit_native {s f : Config} {n out : Nat}
    (h : audit 4 s f n out = true)
    {x : Native} (same : FullMatches (circuit 4) s x) (schedule : Nat → Schedule) :
    ∃ es y count,
      TypedElaboration.hierarchyReplay blueprint es s = some f ∧
      es.length = n ∧ TreeRAM12.cut es = [out] ∧
      Metered (circuit 4) es schedule x y count ∧ FullMatches (circuit 4) f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (circuit 4)) schedule n x = some y ∧
      ((List.range (circuit 4).sites.length).map count).sum +
        ((List.range (circuit 4).sites.length).map (fun i => debt (y.stages i 0))).sum =
      7*n + ((List.range (circuit 4).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  obtain ⟨es,rr,_,len,cut,charged⟩ := audit_sound h
  have shared : Shared (circuit 4) := by rw [← blueprint_exact]; exact flatten_shared _
  obtain ⟨y,count,hist,m⟩ := replay_metered shared rr same.1 schedule
  have run := metered_run hist
  rw [len] at run
  have total := sum_balance hist (List.range (circuit 4).sites.length)
  rw [actual_budget rr] at total
  change _ = TreeRAM12.contacts es + _ at total
  rw [charged] at total
  have hier : TypedElaboration.hierarchyReplay blueprint es s = some f := by
    rw [←TypedElaboration.replay_flatten,blueprint_exact]; exact rr
  exact ⟨es,y,count,hier,len,cut,hist,⟨m,(replay_length rr).trans same.2⟩,run,total⟩

/-- Skip setting the twin marker when entering caller 2.
If the data bit is 1, bank1 is scanned with no marker; the actual
route reaches the distinct fault exit rather than inventing a return. -/
def noTwin : Circuit := ⟨(circuit 4).sites.mapIdx fun i s =>
  if i=6*(markId 4 0 2)+2 then
    {s with wires := s.wires.set 0 (dataEntry 4 .read)}
  else s,(circuit 4).exitCount⟩

set_option maxRecDepth 30000
example : (TreeRAM12.trace noTwin 200 (readStart 4 2 true)).map
    (fun p => p.2.pos) = some (.exit 10) := by decide +kernel
example : TreeRAM12.certify noTwin (readStart 4 2 true) (readFinish 4 2 true) = false := by decide +kernel

/-! Workload comparison, not a universal improvement claim.
Four independent address-reader replicas use 64 sites, same as this
four-caller shared service. A uniform round (one read per caller) uses
48 switch calls in the replicated design vs 216 in the scanning design.
One address SET uses four local writes vs one. Count complete
read/update workload rather than one operation in isolation. -/
def replicatedReadRound : Nat := 4*12
def sharedReadRound : Nat := ((List.range 4).map readCalls).sum

theorem exact_rounds : replicatedReadRound = 48 ∧ sharedReadRound = 216 := by decide

def replicatedWork (readRounds updates : Nat) (old new : Bool) : Nat :=
  48*readRounds+4*updates*writeCalls old new
def sharedWork (readRounds updates : Nat) (old new : Bool) : Nat :=
  216*readRounds+updates*writeCalls old new

theorem crossover_changed (r u : Nat) :
    sharedWork r u false true < replicatedWork r u false true ↔ 168*r < 54*u := by
  simp [sharedWork,replicatedWork,writeCalls,Nat.mul_assoc]; omega
theorem crossover_unchanged (r u : Nat) :
    sharedWork r u false false < replicatedWork r u false false ↔ 168*r < 24*u := by
  simp [sharedWork,replicatedWork,writeCalls,Nat.mul_assoc]; omega

/-- Shared service is smaller in sites for m>4, equal at m=4.
Actual read and update timing was proved for m=4 only, not parametric. -/
theorem footprint_break_even (m : Nat) (h : 4 < m) :
    (circuit m).sites.length < 16*m := by rw [footprint]; omega

#print axioms footprint
#print axioms audit_native
#print axioms crossover_changed
#print axioms crossover_unchanged
#print axioms footprint_break_even
end MarbleCore.SharedAddress

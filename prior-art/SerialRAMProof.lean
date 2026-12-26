import SerialRAMMacro

namespace MarbleCore.SerialRAM12
open PriorArt Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter
open RegisterCell RegisterBank

def macroStart (p : Position) (a : Fin 2) (x y d : Fin 4) : MacroState :=
  ⟨p,logical a x y d⟩

/-- These lists are *proof witnesses* for actual fixed-wire traversals.
The proof-side evaluator checks the successor against the actual exit,
so a guessed or skipped request rejects. Runtime never needs this list. -/
def loadPlan (a : Fin 2) (x y : Fin 4) : List Request :=
  let v := selected a x y
  [⟨0,.read⟩,⟨memory a.val 0,.read⟩,⟨extReg 0,writeValue (v.val%2)⟩,
   ⟨1,.read⟩,⟨memory a.val 1,.read⟩,⟨extReg 1,writeValue (v.val/2)⟩]

def storePlan (a : Fin 2) (d : Fin 4) : List Request :=
  [⟨extReg 0,.read⟩,⟨2+d.val%2,.read⟩,⟨memory a.val 0,writeValue (d.val%2)⟩,
   ⟨extReg 1,.read⟩,⟨4+d.val/2,.read⟩,⟨memory a.val 1,writeValue (d.val/2)⟩]

def addressPlan (v : Fin 2) : List Request :=
  (List.range 6).map fun r => ⟨r,writeValue v.val⟩

def loadOutcome (a : Fin 2) (x y d : Fin 4) : Outcome :=
  ⟨macroStart (.exit 0) a x y (selected a x y),transferCalls a x y d,
    7*transferCalls a x y d,loadCut a x y⟩

def storeOutcome (a : Fin 2) (x y d : Fin 4) : Outcome :=
  ⟨macroStart (.exit 1) a (if a.val=0 then d else x) (if a.val=1 then d else y) d,
    transferCalls a x y d,7*transferCalls a x y d,storeCut a d⟩

def addrOutcome (a v : Fin 2) (x y d : Fin 4) : Outcome :=
  ⟨macroStart (.exit (2+v.val)) v x y d,addressCalls a v,7*addressCalls a v,[]⟩

set_option maxRecDepth 30000
set_option maxHeartbeats 4000000

theorem load_schedule :
    ∀ (a : Fin 2) (x y d : Fin 4),
      accumulate (loadPlan a x y) (macroStart loadEntry a x y d) =
        some (loadOutcome a x y d) := by decide +kernel

theorem store_schedule :
    ∀ (a : Fin 2) (x y d : Fin 4),
      accumulate (storePlan a d) (macroStart storeEntry a x y d) =
        some (storeOutcome a x y d) := by decide +kernel

theorem addr_schedule :
    ∀ (a v : Fin 2) (x y d : Fin 4),
      accumulate (addressPlan v) (macroStart (setAddressEntry v.val) a x y d) =
        some (addrOutcome a v x y d) := by decide +kernel

theorem start_size (p : Position) (a : Fin 2) (x y d : Fin 4) :
    (macroStart p a x y d).bits.length = 12 := by simp [macroStart,logical,word]

/-- A successful positive primitive trace ending at a true terminal has
not exited at an earlier step: terminal positions cannot advance. -/
theorem terminal_first {s f : Config} {es : List Event}
    (rep : replay layout es s = some f) (positive : 0 < es.length) (done : ready f = true) :
    FirstExit (advance layout) (fun z => ready z = true) s f es.length := by
  have path := replay_sound rep
  refine ⟨positive,path,done,?_⟩
  intro i ipos lt
  obtain ⟨t,ht⟩ := run_prefix path (by omega : i ≤ es.length)
  refine ⟨t,ht,?_⟩
  intro stop
  have noMove : advance layout t = none := by
    cases t with
    | mk pos store =>
      cases pos with
      | exit _ => rfl
      | inlet _ _ => simp [ready] at stop
  have eq : es.length = i + (es.length-i-1+1) := by omega
  rw [eq,run_append,ht] at path
  have noRun := terminal_stops (step := Certificate.advance layout) noMove (es.length-i-1)
  simp [noRun] at path

theorem load_honest (a : Fin 2) (x y d : Fin 4) :
    ∃ es, replay layout es (config loadEntry a x y d) = some (loadExpected a x y d) ∧
      FirstExit (advance layout) (fun z => ready z = true)
        (config loadEntry a x y d) (loadExpected a x y d) (transferCalls a x y d) ∧
      es.length = transferCalls a x y d ∧ transcript es = loadCut a x y ∧
      TreeRAM12.contacts es = 7*transferCalls a x y d := by
  obtain ⟨es,rep,len,cost,cut⟩ :=
    accumulate_refines (load_schedule a x y d) (start_size _ a x y d)
  have rr : replay layout es (config loadEntry a x y d) = some (loadExpected a x y d) := rep
  have ll : es.length = transferCalls a x y d := len
  have p : 0 < es.length := by rw [ll]; unfold transferCalls; omega
  have first := terminal_first rr p rfl
  rw [ll] at first
  exact ⟨es,rr,first,ll,cut,cost⟩

theorem store_honest (a : Fin 2) (x y d : Fin 4) :
    ∃ es, replay layout es (config storeEntry a x y d) = some (storeExpected a x y d) ∧
      FirstExit (advance layout) (fun z => ready z = true)
        (config storeEntry a x y d) (storeExpected a x y d) (transferCalls a x y d) ∧
      es.length = transferCalls a x y d ∧ transcript es = storeCut a d ∧
      TreeRAM12.contacts es = 7*transferCalls a x y d := by
  obtain ⟨es,rep,len,cost,cut⟩ :=
    accumulate_refines (store_schedule a x y d) (start_size _ a x y d)
  have rr : replay layout es (config storeEntry a x y d) = some (storeExpected a x y d) := rep
  have ll : es.length = transferCalls a x y d := len
  have p : 0 < es.length := by rw [ll]; unfold transferCalls; omega
  have first := terminal_first rr p rfl
  rw [ll] at first
  exact ⟨es,rr,first,ll,cut,cost⟩

theorem address_honest (a v : Fin 2) (x y d : Fin 4) :
    ∃ es, replay layout es (config (setAddressEntry v.val) a x y d) = some (addressExpected v x y d) ∧
      FirstExit (advance layout) (fun z => ready z = true)
        (config (setAddressEntry v.val) a x y d) (addressExpected v x y d) (addressCalls a v) ∧
      es.length = addressCalls a v ∧ transcript es = [] ∧
      TreeRAM12.contacts es = 7*addressCalls a v := by
  obtain ⟨es,rep,len,cost,cut⟩ :=
    accumulate_refines (addr_schedule a v x y d) (start_size _ a x y d)
  have rr : replay layout es (config (setAddressEntry v.val) a x y d) = some (addressExpected v x y d) := rep
  have ll : es.length = addressCalls a v := len
  have p : 0 < es.length := by rw [ll]; unfold addressCalls; split <;> decide
  have first := terminal_first rr p rfl
  rw [ll] at first
  exact ⟨es,rr,first,ll,cut,cost⟩

#print axioms load_schedule
#print axioms store_schedule
#print axioms addr_schedule
#print axioms load_honest
#print axioms store_honest
#print axioms address_honest
end MarbleCore.SerialRAM12

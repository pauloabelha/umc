import SerialAddressCost

namespace MarbleCore.SerialRAMGenerator.Examples
open PriorArt Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter
open MarbleCore.SerialRAMGenerator
set_option maxRecDepth 30000
set_option maxHeartbeats 4000000

def shape : Shape := ⟨2,2⟩
def words0 : List Nat := [0,1,2,3]
def original : List Bool := logical shape 2 words0 3
def afterHigh : List Bool := setterSpec shape 0 false (levelCount shape 0) 0 original
def afterLow : List Bool := setterSpec shape 1 true (levelCount shape 1) 0 afterHigh

example : afterHigh = logical shape 0 words0 3 := by decide
example : afterLow = logical shape 1 words0 3 := by decide
example : fullAddressBudget shape 2 1 = 324 := by decide
example : (transferSpec shape 1 .load shape.w 0 afterLow).bits =
    logical shape 1 words0 1 := by decide

/-- The actual typed/native contract instantiates on a nontrivial
two-depth case. Writing the most significant address level changes six
physical RegisterCells; their 108 S/L calls transfer no RAM data. -/
example (schedule : Nat → Schedule) :
    ∃ es y count, es.length = 108 ∧
      Metered (layout shape) es schedule
        (prepare (cfg (setAddressBitEntry shape 0 0) original)) y count ∧
      FullMatches (layout shape) (cfg (.exit 2) afterHigh) y ∧
      ((List.range (layout shape).sites.length).map count).sum +
        ((List.range (layout shape).sites.length).map (fun i => debt (y.stages i 0))).sum = 756 := by
  have ar := address_ready shape 2 words0 3
  have init : FullMatches (layout shape) (cfg (setAddressBitEntry shape 0 0) original)
      (prepare (cfg (setAddressBitEntry shape 0 0) original)) :=
    initialCheck_sound (c := layout shape) (s := cfg (setAddressBitEntry shape 0 0) original) (by decide)
  obtain ⟨es,y,count,_,_,len,_,_,_,hist,matched,_,total⟩ :=
    set_address_native shape 2 0 false original (by decide) (by decide) (by decide) ar init schedule
  have total' : ((List.range (layout shape).sites.length).map count).sum +
        ((List.range (layout shape).sites.length).map (fun i => debt (y.stages i 0))).sum = 756 := by
    have zero (l : List Nat) :
        (l.map (fun i => debt ((prepare (cfg (setAddressBitEntry shape 0 0) original)).stages i 0))).sum = 0 := by
      induction l with
      | nil => rfl
      | cons i l ih => simp only [List.map_cons,List.sum_cons]; change 0 + _ = 0; omega
    rw [zero,Nat.add_zero] at total
    exact total
  exact ⟨es,y,count,len,hist,matched,total'⟩

end MarbleCore.SerialRAMGenerator.Examples

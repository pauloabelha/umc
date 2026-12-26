import ReceiptFrame
import BitFlipData
open PriorArt.FullImportCheck UMC.Stack.BitFlip UMC.Stack.ReceiptFrame
def receipts := [receipt000,receipt001,receipt010,receipt011,receipt100,receipt101,receipt110,receipt111]
def projected (r : GameReceipt) (i : Nat) :=
  project i (r.events.toList.map RawEvent.decode) r.initial.toList[i]?
def frameCheck (r : GameReceipt) :=
  (List.range circuit.siteCount).all (fun i => projected r i == r.expected.toList[i]?)
#eval receipts.map frameCheck
#eval receipts.map (fun r => (List.range circuit.siteCount).filter (fun i => r.initial.toList[i]? == r.expected.toList[i]?) |>.length)
#eval receipts.map (fun r => (List.range circuit.siteCount).filter (fun i => !(r.events.any (fun e => e.site == i))) |>.length)
-- Change the claimed final bit at a site never visited by this traversal.
def firstUntouched := (List.range circuit.siteCount).find? (fun i => !(receipt000.events.any (fun e => e.site == i)))
#eval firstUntouched
#eval match firstUntouched with
  | none => false
  | some i => !(frameCheck { receipt000 with expected := receipt000.expected.set! i (1 - receipt000.expected[i]!) })

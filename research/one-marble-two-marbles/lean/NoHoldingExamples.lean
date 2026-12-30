import NoHoldingStrip

/-! Executable smoke tests of the concrete no-holding decision routines. -/
namespace NoHoldingExamples
open NoHolding NoHoldingStrip Strip

def start (xs : List (Site 1)) : State Bool (Site 1) :=
  ⟨fun _ => some (0,0),BatchCuts.count xs,xs,by intro _; rfl⟩

def circuit (head body : Bool → Port 1 × List (Port 1)) : Line Bool 1 where
  spec i :=
    ⟨fun _ => ⟨0,(head i).1,(head i).2⟩,fun _ => ⟨0,(body i).1,(body i).2⟩,fun _ => 0⟩
  unit := by intro i v; unfold dev; split <;> rfl

def ids := [false,true]

def shared := circuit (fun _ => (.right 0,[.stop])) (fun _ => (.left 0,[]))
def closedLoop := circuit (fun _ => (.here 0,[])) (fun _ => (.stop,[]))
def transient := circuit (fun _ => (.right 0,[.stop])) (fun _ => (.right 0,[.left 0]))

#guard solveAll shared (start []) ids
#guard solveAll shared (start [(0,0),(1,0)]) ids
#guard !solveAll closedLoop (start []) ids
#guard !solveAll transient (start []) ids
#guard solveOne transient (start [(0,0)]) false == some 1
#guard solveOne transient (start [(1,0)]) false == some 3
#guard solveOne transient (start [(1,0),(2,0),(2,0)]) false == some 3
#guard solveOne transient (start [(1,0),(1,0)]) false == none

/-- A genuine schedule-dependent instance. The two answers differ
    when only the serial order changes. The promise is essential. -/
def race := circuit (fun _ => (.stop,[.right 0]))
  (fun i => if i then (.stop,[]) else (.right 0,[]))

#guard solveAll race (start []) [false,true]
#guard !solveAll race (start []) [true,false]

#eval [solveAll shared (start []) ids,solveAll transient (start []) ids,
  solveAll race (start []) ids,solveAll race (start []) ids.reverse]
end NoHoldingExamples

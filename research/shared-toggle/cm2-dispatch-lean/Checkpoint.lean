import CM2Dispatch

namespace UMC.CM2Dispatch

open UMC.CounterDispatch
open UMC.CounterLimbs
open UMC.CallerTag (Lane)

def armedAt (width pc : Nat) : List Nat :=
  clearTags pc ++ L.initial true :: clearTags (width-pc-1)

private theorem replicates (a b x : Nat) :
    List.replicate a x ++ List.replicate b x = List.replicate (a+b) x := by
  induction a with
  | zero => simp
  | succ a ih => simp [List.replicate_succ,Nat.succ_add,ih]

theorem clearRepack (width pc : Nat) (within : pc < width) :
    clearTags (pc+1) ++ clearTags (width-pc-1) = clearTags width := by
  unfold clearTags
  rw [replicates]
  congr 1
  omega

theorem enterArm (p : Program) (pc : Nat) (banks : Banks) {i : Instr}
    (wired : lookup p pc = some i) :
    tick p (.ready pc banks (clearTags p.length)) =
      some (.arming pc banks (clearTags pc) (clearTags (p.length-pc-1)) (L.begin .arm false)) := by
  have h := splitClear pc p.length (lookup_lt wired)
  simp [tick,h,L.begin,UMC.CallerTag.begin]

theorem armThenBank (p : Program) (pc : Nat) (banks : Banks) {i : Instr}
    (wired : lookup p pc = some i) :
    interiorRun p (28+1)
      (.arming pc banks (clearTags pc) (clearTags (p.length-pc-1)) (L.begin .arm false)) =
      some (bankEntry i.port banks (armedAt p.length pc)) := by
  have arm := liftArm p pc banks (clearTags pc) (clearTags (p.length-pc-1)) L.armUnmarked
  have connector : interiorRun p 1
      (.arming pc banks (clearTags pc) (clearTags (p.length-pc-1)) ⟨68,L.initial true⟩) =
      some (bankEntry i.port banks (armedAt p.length pc)) := by
    simp [interiorRun,quietTick,State.isCheckpoint,tick,launchBank,wired,armedAt]
  exact interior_chain arm connector

theorem enterPhysical (port : Inlet) (word : List Bool) (idle : Parked) (tags : List Nat) :
    bankEntry port (replace port.1 (physical word) idle) tags =
      .banking port.1 idle tags (T.start port.2 word) := by
  rcases port with ⟨side,cmd⟩
  cases side <;> cases cmd <;> rfl

def outputLane : T.Output → Option Lane
  | .incremented | .zero => some .zero
  | .decremented => some .positive
  | .overflow => none

theorem bankConnector (p : Program) (side : Side) (idle : Parked) (tags : List Nat)
    (out : T.Output) (bits : Parked) {lane : Lane} (path : outputLane out = some lane) :
    interiorRun p 1 (.banking side idle tags (.done out bits.memory bits.tag)) =
      some (.selecting (replace side bits idle) (S.enter lane [] tags)) := by
  cases out <;> simp [outputLane] at path
  all_goals subst lane; rfl

theorem scanThenReady (p : Program) (pc next : Nat) (banks : Banks)
    {i : Instr} {lane : Lane} (wired : lookup p pc = some i)
    (target : i.continuation pc lane = some next) :
    interiorRun p (44*pc+72+1) (.selecting banks (S.enter lane [] (armedAt p.length pc))) =
      some (arrive p next banks (clearTags p.length)) := by
  have scan := S.firstMark lane pc [] (clearTags (p.length-pc-1))
  simp only [List.length_nil,Nat.zero_add,List.reverse_nil,List.nil_append] at scan
  have misses := liftScan p banks scan
  have pack := clearRepack p.length pc (lookup_lt wired)
  have connector : interiorRun p 1
      (.selecting banks (.done (.selected lane pc)
        (List.replicate (pc+1) (L.initial false) ++ clearTags (p.length-pc-1)))) =
      some (arrive p next banks (clearTags p.length)) := by
    change interiorRun p 1
      (.selecting banks (.done (.selected lane pc)
        (clearTags (pc+1) ++ clearTags (p.length-pc-1)))) = _
    rw [pack]
    simp [interiorRun,quietTick,State.isCheckpoint,tick,scanExit,wired,target]
  exact interior_chain misses connector

private theorem begins {p : Program} {n : Nat} {initial here final : State}
    (entryStep : tick p initial = some here)
    (walk : interiorRun p n here = some final) :
    firstCheckpoint p n initial = some final := by
  rw [firstCheckpoint,entryStep]
  exact walk

/-- Main dispatcher theorem for any wired instruction in any finite
    program. Check the given bank passage using the local theorem,
    then its specific lane takes the matching fixed continuation.
    Only the active bank changes, and every caller mark is cleared.
    firstCheckpoint performs the external entry once and refuses any
    intermediate public checkpoint, so none can be skipped. -/
theorem returningStep (p : Program) (pc next : Nat) (idle : Parked) (word changed : List Bool)
    {i : Instr} {out : T.Output} {lane : Lane} {k : Nat} (wired : lookup p pc = some i)
    (transfer : T.run k (T.start i.port.2 word) = some (.done out (paired changed) (L.init false)))
    (direction : outputLane out = some lane)
    (target : i.continuation pc lane = some next) :
    firstCheckpoint p (28+1+k+1+(44*pc+72+1))
      (.ready pc (replace i.port.1 (physical word) idle) (clearTags p.length)) =
      some (arrive p next (replace i.port.1 (physical changed) idle) (clearTags p.length)) := by
  have arm := armThenBank p pc (replace i.port.1 (physical word) idle) wired
  have bank := liftBank p i.port.1 idle (armedAt p.length pc) transfer
  rw [← enterPhysical i.port word idle (armedAt p.length pc)] at bank
  have connector := bankConnector p i.port.1 idle (armedAt p.length pc)
    out (physical changed) direction
  have two := interior_chain arm bank
  have three := interior_chain two connector
  have last := scanThenReady p pc next (replace i.port.1 (physical changed) idle) wired target
  exact begins (enterArm p pc _ wired) (interior_chain three last)


/-- A successful checkpoint proof cannot hide an earlier public point:
    the same ordinary prefix identifies the interior path, and its
    next transition would be rejected by the observer at a checkpoint. -/
theorem noEarlierCheckpoint {p : Program} {k m : Nat} {s early goal : State}
    (first : firstCheckpoint p (k+(m+1)) s = some goal)
    (seen : run p (k+1) s = some early) (publicPoint : early.isCheckpoint = true) : False := by
  cases start : tick p s with
  | none => simp [firstCheckpoint,start] at first
  | some after =>
    simp [firstCheckpoint,start] at first
    rw [interior_append] at first
    cases path : interiorRun p k after with
    | none => simp [path] at first
    | some reached =>
      have same := realizes path
      simp [run,start,same] at seen
      subst early
      simp [path,interiorRun,quietTick,publicPoint] at first

theorem incInstruction (p : Program) (pc : Nat) (side : Side) (idle : Parked)
    (word : List Bool) (wired : lookup p pc = some (.inc side))
    (nonempty : word ≠ []) (room : value word + 1 < capacity word) :
    let out := scan .inc word
    firstCheckpoint p (28+1+out.visits+1+(44*pc+72+1))
      (.ready pc (replace side (physical word) idle) (clearTags p.length)) =
      some (arrive p (pc+1) (replace side (physical out.bits) idle) (clearTags p.length))
    ∧ value out.bits = value word + 1 := by
  obtain ⟨walk,math⟩ := T.increment word nonempty room
  exact ⟨returningStep p pc (pc+1) idle word _ wired walk rfl rfl, math⟩

theorem decInstruction (p : Program) (pc target : Nat) (side : Side) (idle : Parked)
    (word : List Bool) (wired : lookup p pc = some (.dec side target))
    (nonempty : word ≠ []) (positive : 0 < value word) :
    let out := scan .dec word
    firstCheckpoint p (28+1+(10+out.visits+6)+1+(44*pc+72+1))
      (.ready pc (replace side (physical word) idle) (clearTags p.length)) =
      some (arrive p target (replace side (physical out.bits) idle) (clearTags p.length))
    ∧ value out.bits + 1 = value word := by
  obtain ⟨walk,math⟩ := T.decrement word nonempty positive
  exact ⟨returningStep p pc target idle word _ wired walk rfl rfl, math⟩

theorem zeroInstruction (p : Program) (pc target : Nat) (side : Side) (idle : Parked)
    (word : List Bool) (wired : lookup p pc = some (.dec side target))
    (nonempty : word ≠ []) (empty : value word = 0) :
    firstCheckpoint p (28+1+(10+2*word.length+2*word.length+2)+1+(44*pc+72+1))
      (.ready pc (replace side (physical word) idle) (clearTags p.length)) =
      some (arrive p (pc+1) (replace side (physical word) idle) (clearTags p.length)) :=
  returningStep p pc (pc+1) idle word word wired (T.zero word nonempty empty) rfl rfl

theorem capacityInstruction (p : Program) (pc : Nat) (side : Side) (idle : Parked)
    (word : List Bool) (wired : lookup p pc = some (.inc side))
    (nonempty : word ≠ []) (full : value word + 1 = capacity word) :
    let out := scan .inc word
    firstCheckpoint p (28+1+(out.visits+2+10)+1)
      (.ready pc (replace side (physical word) idle) (clearTags p.length)) =
      some (.stopped (.capacity side) (replace side (physical out.bits) idle) (armedAt p.length pc))
    ∧ value out.bits = 0 := by
  obtain ⟨walk,math⟩ := T.overflow word nonempty full
  refine ⟨?_,math⟩
  unfold firstCheckpoint
  rw [enterArm p pc _ wired]
  have arm := armThenBank p pc (replace side (physical word) idle) wired
  have bank := liftBank p side idle (armedAt p.length pc) walk
  rw [← enterPhysical (side,.inc) word idle (armedAt p.length pc)] at bank
  exact interior_chain (interior_chain arm bank) (by rfl)

#print axioms returningStep
#print axioms incInstruction
#print axioms decInstruction
#print axioms zeroInstruction
#print axioms capacityInstruction
#print axioms noEarlierCheckpoint

end UMC.CM2Dispatch

import SerialRAM12Native

/-! Exit redirection is static wiring and preserves literal local
events until the native local crossing exits its cell. The global
continuation can enter another register component, but the same
already checked local operation remains valid. -/
namespace MarbleCore.SerialRAM12
open PriorArt Certificate HierarchicalReceipt Common
open RegisterCell RegisterBank

def renameExit (f : Nat → Position) : Position → Position
  | .inlet s p => .inlet s p
  | .exit p => f p

def redirect (c : Circuit) (f : Nat → Position) : Circuit :=
  ⟨c.sites.map fun s => {s with wires := s.wires.map (renameExit f)},4⟩

def redirectConfig (f : Nat → Position) (s : Config) : Config :=
  ⟨renameExit f s.pos,s.state⟩

def redirectEvent (f : Nat → Position) (e : Event) : Event :=
  {e with next := renameExit f e.next}

theorem event_redirect {c : Circuit} {f : Nat → Position} {s t : Config} {e : Event}
    (h : eventStep c s = some (e,t)) :
    eventStep (redirect c f) (redirectConfig f s) =
      some (redirectEvent f e, redirectConfig f t) := by
  rcases s with ⟨p,store⟩
  cases p with
  | exit o => simp [eventStep] at h
  | inlet i p =>
    simp only [eventStep] at h
    cases hs : c.sites[i]? with
    | none => simp [hs] at h
    | some site =>
      cases hb : store[i]? with
      | none => simp [hs,hb] at h
      | some old =>
        cases hr : site.component.rows.find? (fun r => r.inlet == p && r.old == old) with
        | none => simp [hs,hb,hr] at h
        | some row =>
          cases hw : site.wires[row.outlet]? with
          | none => simp [hs,hb,hr,hw] at h
          | some next =>
            simp [hs,hb,hr,hw] at h
            obtain ⟨rfl,rfl⟩ := h
            simp [eventStep,redirect,redirectConfig,renameExit,redirectEvent,
              List.getElem?_map,hs,hb,hr,hw]

theorem replay_redirect {c : Circuit} {f : Nat → Position} {s t : Config} {es : List Event}
    (h : replay c es s = some t) :
    replay (redirect c f) (es.map (redirectEvent f)) (redirectConfig f s) =
      some (redirectConfig f t) := by
  induction es generalizing s with
  | nil =>
    simp [replay] at h; subst t; rfl
  | cons e es ih =>
    simp only [replay] at h
    cases z : checkEvent c e s with
    | none => simp [z] at h
    | some u =>
      have move := event_redirect (f := f) (checkEvent_sound z).1
      have checked : checkEvent (redirect c f) (redirectEvent f e) (redirectConfig f s) =
          some (redirectConfig f u) := by simp [checkEvent,move]
      have tail := ih (by simpa [z] using h)
      simp [replay,checked,tail]

def exitWire (p : Nat) : Position := continuation (p/4) (p%4)

/- The retargeting table is exactly the actual serial RAM layout. -/
set_option maxRecDepth 30000 in
theorem layout_redirect : redirect (bankCircuit 12) exitWire = layout := by decide +kernel

def callConfig (bits : List Bool) (r : Nat) (op : Operation) : Config :=
  ⟨call r op,readyStateBank bits⟩

def afterCall (pre : List Bool) (old : Bool) (post : List Bool) (op : Operation) : Config :=
  ⟨continuation pre.length (exitPort old op),readyStateBank (pre ++ newBit old op :: post)⟩

theorem call_lift_exact (pre post : List Bool) (old : Bool) (op : Operation) :
    redirectConfig exitWire (liftConfig pre post (beginState old op)) =
      callConfig (pre ++ old :: post) pre.length op := by
  cases op <;> simp [redirectConfig,liftConfig,beginState,shiftPosition,call,entry,opCode,
    positionCode,entryMap,renameExit,callConfig,readyStateBank,List.flatMap_append,List.append_assoc]

theorem finish_lift_exact (pre post : List Bool) (old : Bool) (op : Operation) :
    redirectConfig exitWire (liftConfig pre post (finishState old op)) =
      afterCall pre old post op := by
  have o : exitPort old op < 4 := by cases old <;> cases op <;> decide
  have div : (4*pre.length + exitPort old op)/4 = pre.length := by omega
  have mod : (4*pre.length + exitPort old op)%4 = exitPort old op := by omega
  simp [redirectConfig,liftConfig,finishState,shiftPosition,renameExit,exitWire,
    div,mod,afterCall,readyStateBank,List.flatMap_append,List.append_assoc]

/-- Compose a local checked cell call into the actual serial RAM netlist.
Both the exact local cost and the entire resulting ready-state bank are
proved without enumerating all values of the unrelated memory bits. -/
theorem routed_call (pre post : List Bool) (old : Bool) (op : Operation)
    (size : pre.length+1+post.length = 12) :
    ∃ es, replay layout es (callConfig (pre ++ old :: post) pre.length op) =
      some (afterCall pre old post op) ∧
      es.length = RegisterCell.visits old op ∧
      (es.map (fun e => OneBarrelReceiptAdapter.cost (e.inlet == 1))).sum =
        chargedContacts old op := by
  dsimp only
  obtain ⟨_,_,es,h,len,_,_,charged⟩ := bank_honesty pre post old op
  rw [size] at h
  have rr := replay_redirect (f := exitWire) h
  rw [layout_redirect,call_lift_exact,finish_lift_exact] at rr
  refine ⟨es.map (redirectEvent exitWire),rr,by simpa using len,?_⟩
  simpa [List.map_map,redirectEvent,Function.comp_def] using charged

#print axioms event_redirect
#print axioms replay_redirect
#print axioms layout_redirect
#print axioms routed_call
end MarbleCore.SerialRAM12
